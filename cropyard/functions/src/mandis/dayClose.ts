import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import { HttpsError, onCall } from 'firebase-functions/v2/https';
import { requireAuth, requireMember, requireString } from '../common/auth';
import { CALLABLE } from '../common/options';
import { istDayKey, isDayKey } from '../common/time';
import { PLANS, effectivePlan, type SubscriptionState } from '../config/plans';

export interface CashMovement {
  kind: 'ledger' | 'expense' | 'buyerPayment';
  direction: 'in' | 'out';
  amountPaise: number;
}

/** Cash book for one day: opening + money in − money out = closing (cash only). */
export function cashSummary(openingPaise: number, movements: CashMovement[]) {
  const inPaise = movements.filter((m) => m.direction === 'in').reduce((s, m) => s + m.amountPaise, 0);
  const outPaise = movements.filter((m) => m.direction === 'out').reduce((s, m) => s + m.amountPaise, 0);
  return { openingPaise, inPaise, outPaise, closingPaise: openingPaise + inPaise - outPaise };
}

/**
 * Shows (dryRun) or closes a business day. After closing, no entries can be posted for that day;
 * corrections go on a later day as reversals.
 */
export const closeDay = onCall<{ mandiId: string; dayKey?: string; dryRun?: boolean }>(CALLABLE, async (req) => {
  const uid = requireAuth(req);
  const mandiId = requireString(req.data?.mandiId, 'mandiId', 64);
  const dayKey = req.data?.dayKey && isDayKey(req.data.dayKey) ? req.data.dayKey : istDayKey(Date.now());
  await requireMember(mandiId, uid, { permission: req.data?.dryRun ? undefined : 'closeDay' });

  const db = getFirestore();
  const mandiRef = db.doc(`mandis/${mandiId}`);
  const mandi = await mandiRef.get();
  const { plan } = effectivePlan(mandi.get('subscription') as SubscriptionState, Date.now());
  if (!PLANS[plan].features.cashRegister) throw new HttpsError('failed-precondition', 'PLAN_FEATURE:cashRegister');

  const [prev, ledger, expenses, payments] = await Promise.all([
    mandiRef.collection('dayClose').where('dayKey', '<', dayKey).orderBy('dayKey', 'desc').limit(1).get(),
    mandiRef.collection('ledger').where('dayKey', '==', dayKey).where('mode', '==', 'cash').get(),
    mandiRef.collection('expenses').where('dayKey', '==', dayKey).where('mode', '==', 'cash').get(),
    db.collectionGroup('payments').where('mandiId', '==', mandiId).where('dayKey', '==', dayKey).where('mode', '==', 'cash').get(),
  ]);
  const movements: CashMovement[] = [
    // Farmer pays cash → in. Mandi gives a cash advance → out.
    ...ledger.docs.map((d) => ({ kind: 'ledger' as const, direction: (d.get('direction') === 'credit' ? 'in' : 'out') as 'in' | 'out', amountPaise: d.get('amountPaise') as number })),
    ...expenses.docs.map((d) => ({ kind: 'expense' as const, direction: 'out' as const, amountPaise: d.get('amountPaise') as number })),
    ...payments.docs.map((d) => ({ kind: 'buyerPayment' as const, direction: 'in' as const, amountPaise: d.get('amountPaise') as number })),
  ];
  const opening = prev.empty ? 0 : ((prev.docs[0].get('closingPaise') as number) ?? 0);
  const summary = cashSummary(opening, movements);
  if (req.data?.dryRun) return { dayKey, ...summary, closed: false };

  const ref = mandiRef.collection('dayClose').doc(dayKey);
  try {
    await ref.create({ dayKey, ...summary, entries: movements.length, closedBy: uid, closedAt: FieldValue.serverTimestamp() });
  } catch {
    throw new HttpsError('already-exists', 'DAY_CLOSED');
  }
  return { dayKey, ...summary, closed: true };
});
