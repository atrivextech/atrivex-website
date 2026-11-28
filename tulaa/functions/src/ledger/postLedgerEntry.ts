import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import { HttpsError, onCall } from 'firebase-functions/v2/https';
import { requireAuth, requireMember, requireString } from '../common/auth';
import { CALLABLE } from '../common/options';
import { istDayKey, isDayKey, daysBetween } from '../common/time';
import { PLANS, effectivePlan, type SubscriptionState } from '../config/plans';
import type { EntryType } from './interest';

interface Input {
  mandiId: string;
  farmerId: string;
  type: EntryType;
  /** Only for ADJUSTMENT; every other type has a fixed direction. */
  direction?: 'debit' | 'credit';
  amountPaise: number;
  mode: 'cash' | 'bank' | 'upi' | 'crop';
  note?: string;
  /** For REVERSAL: the entry being cancelled. */
  refEntryId?: string;
  /** Defaults to today (IST). Back-dating is limited to MAX_BACKDATE_DAYS and to days not yet closed. */
  dayKey?: string;
  /**
   * Id generated on the phone (e.g. a UUID). Makes retries from the offline outbox safe:
   * sending the same entry twice never posts it twice.
   */
  clientEntryId: string;
  deliveryId?: string;
}

const FIXED_DIRECTION: Partial<Record<EntryType, 'debit' | 'credit'>> = {
  ADVANCE: 'debit',
  INTEREST: 'debit',
  REPAYMENT: 'credit',
  CROP_SETTLEMENT: 'credit',
};
const TYPES: EntryType[] = ['ADVANCE', 'REPAYMENT', 'CROP_SETTLEMENT', 'INTEREST', 'ADJUSTMENT', 'REVERSAL'];
const MODES = ['cash', 'bank', 'upi', 'crop'];
const MAX_AMOUNT_PAISE = 10_00_00_000_00; // ₹10 crore per entry — guards against typos
const MAX_BACKDATE_DAYS = 7;

/**
 * The only way to change a farmer's balance. Appends one ledger entry and updates the
 * balance in the same transaction. Entries are never edited; mistakes are REVERSALs.
 */
export const postLedgerEntry = onCall<Input>(CALLABLE, async (req) => {
  const uid = requireAuth(req);
  const d = req.data ?? ({} as Input);
  const mandiId = requireString(d.mandiId, 'mandiId', 64);
  const farmerId = requireString(d.farmerId, 'farmerId', 64);
  const clientEntryId = requireString(d.clientEntryId, 'clientEntryId', 64);
  if (!/^[A-Za-z0-9_-]{8,64}$/.test(clientEntryId)) throw new HttpsError('invalid-argument', 'Bad clientEntryId.');
  if (!TYPES.includes(d.type)) throw new HttpsError('invalid-argument', 'Bad entry type.');
  if (!MODES.includes(d.mode)) throw new HttpsError('invalid-argument', 'Bad payment mode.');
  if (d.type !== 'REVERSAL' && (!Number.isInteger(d.amountPaise) || d.amountPaise <= 0 || d.amountPaise > MAX_AMOUNT_PAISE)) {
    throw new HttpsError('invalid-argument', 'Amount must be a whole number of paise, above zero.');
  }
  const today = istDayKey(Date.now());
  const dayKey = d.dayKey ?? today;
  if (!isDayKey(dayKey) || dayKey > today || daysBetween(dayKey, today) > MAX_BACKDATE_DAYS) {
    throw new HttpsError('invalid-argument', `Date must be within the last ${MAX_BACKDATE_DAYS} days.`);
  }

  const member = await requireMember(mandiId, uid, {
    permission: d.type === 'INTEREST' || d.type === 'ADJUSTMENT' ? 'editInterest' : undefined,
  });

  const db = getFirestore();
  const mandiRef = db.doc(`mandis/${mandiId}`);
  const farmerRef = mandiRef.collection('farmers').doc(farmerId);
  const entryRef = mandiRef.collection('ledger').doc(clientEntryId);
  const dayCloseRef = mandiRef.collection('dayClose').doc(dayKey);
  const refEntryRef = d.refEntryId ? mandiRef.collection('ledger').doc(d.refEntryId) : null;

  return db.runTransaction(async (tx) => {
    const [existing, mandi, farmer, dayClose, refEntry] = await Promise.all([
      tx.get(entryRef),
      tx.get(mandiRef),
      tx.get(farmerRef),
      tx.get(dayCloseRef),
      refEntryRef ? tx.get(refEntryRef) : Promise.resolve(null),
    ]);

    if (existing.exists) {
      // Same request retried from the offline outbox: return what was posted.
      if (existing.get('farmerId') !== farmerId) throw new HttpsError('already-exists', 'clientEntryId reused.');
      return { entryId: entryRef.id, balanceAfterPaise: existing.get('balanceAfterPaise') as number, duplicate: true };
    }
    if (!mandi.exists || !farmer.exists) throw new HttpsError('not-found', 'Mandi or farmer not found.');

    const sub = mandi.get('subscription') as SubscriptionState;
    const { plan, mode } = effectivePlan(sub, Date.now());
    if (mode === 'readOnly') throw new HttpsError('failed-precondition', 'PLAN_EXPIRED');
    if (dayClose.exists) throw new HttpsError('failed-precondition', 'DAY_CLOSED');
    if (d.type === 'ADVANCE' && farmer.get('status') !== 'active') {
      throw new HttpsError('failed-precondition', 'Farmer is archived. Reactivate first.');
    }

    let direction: 'debit' | 'credit';
    let amountPaise = d.amountPaise;
    if (d.type === 'REVERSAL') {
      if (!refEntry?.exists) throw new HttpsError('not-found', 'Entry to reverse not found.');
      if (refEntry.get('farmerId') !== farmerId) throw new HttpsError('invalid-argument', 'Entry belongs to another farmer.');
      if (refEntry.get('type') === 'REVERSAL') throw new HttpsError('invalid-argument', 'Cannot reverse a reversal.');
      if (refEntry.get('reversedBy')) throw new HttpsError('failed-precondition', 'Entry already reversed.');
      direction = refEntry.get('direction') === 'debit' ? 'credit' : 'debit';
      amountPaise = refEntry.get('amountPaise') as number;
    } else if (d.type === 'ADJUSTMENT') {
      if (d.direction !== 'debit' && d.direction !== 'credit') throw new HttpsError('invalid-argument', 'Pick debit or credit.');
      direction = d.direction;
    } else {
      direction = FIXED_DIRECTION[d.type] as 'debit' | 'credit';
    }

    const before = (farmer.get('balancePaise') as number) ?? 0;
    const balanceAfterPaise = before + (direction === 'debit' ? amountPaise : -amountPaise);
    const needsAck = d.type === 'ADVANCE' && PLANS[plan].features.farmerOtpConfirmation;

    tx.set(entryRef, {
      farmerId,
      type: d.type,
      direction,
      amountPaise,
      mode: d.mode,
      dayKey,
      note: d.note?.slice(0, 300) ?? null,
      refEntryId: d.refEntryId ?? null,
      deliveryId: d.deliveryId ?? null,
      ack: { status: needsAck ? 'pending' : 'notRequired' },
      balanceAfterPaise,
      createdBy: uid,
      createdByRole: member.role,
      createdAt: FieldValue.serverTimestamp(),
    });
    tx.update(farmerRef, { balancePaise: balanceAfterPaise, lastEntryAt: FieldValue.serverTimestamp() });
    if (refEntryRef) tx.update(refEntryRef, { reversedBy: entryRef.id });

    return { entryId: entryRef.id, balanceAfterPaise, duplicate: false };
  });
});
