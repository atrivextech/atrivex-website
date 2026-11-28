import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import { HttpsError, onCall } from 'firebase-functions/v2/https';
import { requireAuth, requireString } from '../common/auth';
import { CALLABLE } from '../common/options';
import { istDayKey, isDayKey } from '../common/time';
import { computeInterest, type InterestRule, type LedgerEntryLite } from './interest';

/** The mandi's interest rule, overridden per farmer when set (e.g. interest-free if crop is sold here). */
export function interestRuleFrom(mandiSettings: unknown, farmerOverride: unknown): InterestRule {
  const base = (mandiSettings as { interest?: Partial<InterestRule> } | undefined)?.interest ?? {};
  const o = (farmerOverride as Partial<InterestRule> | undefined) ?? {};
  const merged = { ...base, ...o };
  return {
    mode: merged.mode === 'simple' ? 'simple' : 'none',
    rateBpsPerMonth: Number.isInteger(merged.rateBpsPerMonth) ? (merged.rateBpsPerMonth as number) : 0,
    graceDays: merged.graceDays ?? 0,
    penaltyAfterDays: merged.penaltyAfterDays,
    penaltyRateBpsPerMonth: merged.penaltyRateBpsPerMonth,
  };
}

/** Is the caller a member of the mandi, or the farmer themselves (farmer app)? */
async function canSeeFarmer(mandiId: string, farmerId: string, uid: string): Promise<boolean> {
  const db = getFirestore();
  const [member, access] = await Promise.all([
    db.doc(`mandis/${mandiId}/members/${uid}`).get(),
    db.doc(`mandis/${mandiId}/farmerAccess/${uid}`).get(),
  ]);
  return member.exists || (access.exists && access.get('farmerId') === farmerId);
}

/**
 * Farmer statement: ledger entries plus interest worked out by the server's interest engine,
 * so the owner's app, the farmer's app and printed statements always agree.
 */
export const farmerStatement = onCall<{ mandiId: string; farmerId: string; asOf?: string }>(CALLABLE, async (req) => {
  const uid = requireAuth(req);
  const mandiId = requireString(req.data?.mandiId, 'mandiId', 64);
  const farmerId = requireString(req.data?.farmerId, 'farmerId', 64);
  const asOf = req.data?.asOf && isDayKey(req.data.asOf) ? req.data.asOf : istDayKey(Date.now());
  if (!(await canSeeFarmer(mandiId, farmerId, uid))) throw new HttpsError('permission-denied', 'Not allowed.');

  const db = getFirestore();
  const [mandi, farmer, ledger] = await Promise.all([
    db.doc(`mandis/${mandiId}`).get(),
    db.doc(`mandis/${mandiId}/farmers/${farmerId}`).get(),
    db.collection(`mandis/${mandiId}/ledger`).where('farmerId', '==', farmerId).orderBy('dayKey').orderBy('createdAt').limit(2000).get(),
  ]);
  if (!farmer.exists) throw new HttpsError('not-found', 'Farmer not found.');

  const entries = ledger.docs.map((d) => ({
    id: d.id,
    dayKey: d.get('dayKey') as string,
    type: d.get('type'),
    direction: d.get('direction'),
    amountPaise: d.get('amountPaise') as number,
    refEntryId: (d.get('refEntryId') as string | null) ?? null,
    mode: d.get('mode') as string,
    note: (d.get('note') as string | null) ?? null,
    balanceAfterPaise: d.get('balanceAfterPaise') as number,
    ack: (d.get('ack.status') as string) ?? 'notRequired',
    reversedBy: (d.get('reversedBy') as string | undefined) ?? null,
  }));
  const rule = interestRuleFrom(mandi.get('settings'), farmer.get('interestOverride'));
  const interest = computeInterest(entries as LedgerEntryLite[], rule, asOf);
  return {
    farmer: { id: farmer.id, name: farmer.get('name'), phone: farmer.get('phone'), village: farmer.get('village'), balancePaise: farmer.get('balancePaise') },
    mandi: { name: mandi.get('name'), gstin: mandi.get('gstin') ?? null, village: mandi.get('village') ?? null, district: mandi.get('district') },
    rule,
    asOf,
    interest,
    entries: entries.slice(-500),
  };
});

/** Farmer (in the farmer app, signed in by OTP) confirms or disputes an advance recorded against them. */
export const respondToEntry = onCall<{ mandiId: string; entryId: string; decision: 'confirmed' | 'disputed'; note?: string }>(
  CALLABLE,
  async (req) => {
    const uid = requireAuth(req);
    const mandiId = requireString(req.data?.mandiId, 'mandiId', 64);
    const entryId = requireString(req.data?.entryId, 'entryId', 64);
    const decision = req.data?.decision;
    if (decision !== 'confirmed' && decision !== 'disputed') throw new HttpsError('invalid-argument', 'Bad decision.');
    const db = getFirestore();
    const access = await db.doc(`mandis/${mandiId}/farmerAccess/${uid}`).get();
    if (!access.exists) throw new HttpsError('permission-denied', 'Not your account.');
    const ref = db.doc(`mandis/${mandiId}/ledger/${entryId}`);
    await db.runTransaction(async (tx) => {
      const e = await tx.get(ref);
      if (!e.exists || e.get('farmerId') !== access.get('farmerId')) throw new HttpsError('not-found', 'Entry not found.');
      if (e.get('ack.status') !== 'pending') throw new HttpsError('failed-precondition', 'Already answered.');
      tx.update(ref, {
        ack: { status: decision, method: 'farmer_app', at: FieldValue.serverTimestamp(), by: uid, note: req.data?.note?.slice(0, 300) ?? null },
      });
    });
    return { ok: true };
  },
);
