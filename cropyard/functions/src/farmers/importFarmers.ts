import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import { HttpsError, onCall } from 'firebase-functions/v2/https';
import { requireAuth, requireMember, requireString } from '../common/auth';
import { CALLABLE } from '../common/options';
import { istDayKey } from '../common/time';
import { PLANS, effectivePlan, limitsFor, type SubscriptionState } from '../config/plans';
import { writeEntry } from '../ledger/writeEntry';
import { normalizeIndianMobile } from './addFarmer';

interface Row {
  name: string;
  phone: string;
  village?: string;
  /** Amount the farmer already owes from the paper khata (paise). Posted as an opening-balance entry. */
  openingBalancePaise?: number;
}

export interface RowResult {
  row: number;
  status: 'added' | 'duplicate' | 'invalid' | 'limit';
  farmerId?: string;
  reason?: string;
}

const MAX_ROWS = 100;

/** Moves an existing paper khata into the app: farmers + opening balances, within plan limits. */
export const importFarmers = onCall<{ mandiId: string; rows: Row[] }>(CALLABLE, async (req) => {
  const uid = requireAuth(req);
  const mandiId = requireString(req.data?.mandiId, 'mandiId', 64);
  const rows = req.data?.rows;
  if (!Array.isArray(rows) || rows.length === 0 || rows.length > MAX_ROWS) {
    throw new HttpsError('invalid-argument', `Send 1–${MAX_ROWS} rows at a time.`);
  }
  const member = await requireMember(mandiId, uid, { roles: ['owner', 'manager'] });

  const db = getFirestore();
  const mandiRef = db.doc(`mandis/${mandiId}`);
  const today = istDayKey(Date.now());

  return db.runTransaction(async (tx) => {
    const mandi = await tx.get(mandiRef);
    if (!mandi.exists) throw new HttpsError('not-found', 'Mandi not found.');
    const sub = mandi.get('subscription') as SubscriptionState;
    const now = Date.now();
    const { plan, mode } = effectivePlan(sub, now);
    if (mode === 'readOnly') throw new HttpsError('failed-precondition', 'PLAN_EXPIRED');
    if (!PLANS[plan].features.excelImport) throw new HttpsError('failed-precondition', 'PLAN_FEATURE:excelImport');

    const phones = rows.map((r) => normalizeIndianMobile(r?.phone ?? ''));
    const valid = phones.filter((p): p is string => p !== null);
    const existing = new Set<string>();
    for (let i = 0; i < valid.length; i += 30) {
      const chunk = valid.slice(i, i + 30);
      const snap = await tx.get(mandiRef.collection('farmers').where('phone', 'in', chunk));
      snap.docs.forEach((d) => existing.add(d.get('phone') as string));
    }

    let active = (mandi.get('counts.activeFarmers') as number) ?? 0;
    const limit = limitsFor(sub, now).activeFarmers;
    const seen = new Set<string>();
    const results: RowResult[] = [];
    rows.forEach((r, i) => {
      const phone = phones[i];
      const name = typeof r?.name === 'string' ? r.name.trim().slice(0, 120) : '';
      const opening = r?.openingBalancePaise ?? 0;
      if (!name || !phone || !Number.isInteger(opening) || opening < 0) {
        results.push({ row: i + 1, status: 'invalid', reason: !phone ? 'mobile' : !name ? 'name' : 'balance' });
        return;
      }
      if (existing.has(phone) || seen.has(phone)) {
        results.push({ row: i + 1, status: 'duplicate' });
        return;
      }
      if (active >= limit) {
        results.push({ row: i + 1, status: 'limit' });
        return;
      }
      seen.add(phone);
      active++;
      const farmerRef = mandiRef.collection('farmers').doc();
      tx.set(farmerRef, {
        name,
        phone,
        village: r.village?.trim().slice(0, 80) ?? null,
        locale: null,
        ids: [],
        consent: { at: FieldValue.serverTimestamp(), method: 'import', by: uid, version: 1 },
        balancePaise: 0,
        status: 'active',
        createdBy: uid,
        createdAt: FieldValue.serverTimestamp(),
      });
      if (opening > 0) {
        writeEntry(tx, {
          farmerRef,
          entryRef: mandiRef.collection('ledger').doc(),
          farmerId: farmerRef.id,
          balanceBeforePaise: 0,
          type: 'ADVANCE',
          direction: 'debit',
          amountPaise: opening,
          mode: 'cash',
          dayKey: today,
          note: 'Opening balance (imported from paper khata)',
          ackPending: false,
          createdBy: uid,
          createdByRole: member.role,
        });
      }
      results.push({ row: i + 1, status: 'added', farmerId: farmerRef.id });
    });
    tx.update(mandiRef, { 'counts.activeFarmers': active });
    return { results, added: results.filter((x) => x.status === 'added').length };
  });
});
