import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import { HttpsError, onCall } from 'firebase-functions/v2/https';
import { requireAuth, requireMember, requireString } from '../common/auth';
import { CALLABLE } from '../common/options';
import { istDayKey } from '../common/time';
import { PLANS, effectivePlan, type SubscriptionState } from '../config/plans';
import { normalizeIndianMobile } from '../farmers/addFarmer';

/** Premium only: godown stock, buyers (wholesalers) and sales. */
async function requirePremium(mandiId: string) {
  const mandi = await getFirestore().doc(`mandis/${mandiId}`).get();
  const { plan, mode } = effectivePlan(mandi.get('subscription') as SubscriptionState, Date.now());
  if (mode === 'readOnly') throw new HttpsError('failed-precondition', 'PLAN_EXPIRED');
  if (!PLANS[plan].features.stockAndBuyers) throw new HttpsError('failed-precondition', 'PLAN_FEATURE:stockAndBuyers');
}

export const upsertBuyer = onCall<{ mandiId: string; buyerId?: string; name: string; phone?: string; gstin?: string; city?: string }>(
  CALLABLE,
  async (req) => {
    const uid = requireAuth(req);
    const mandiId = requireString(req.data?.mandiId, 'mandiId', 64);
    const name = requireString(req.data?.name, 'name', 120);
    await requireMember(mandiId, uid, { roles: ['owner', 'manager'] });
    await requirePremium(mandiId);
    const phone = req.data?.phone ? normalizeIndianMobile(req.data.phone) : null;
    const col = getFirestore().collection(`mandis/${mandiId}/buyers`);
    const ref = req.data?.buyerId ? col.doc(req.data.buyerId) : col.doc();
    const data: Record<string, unknown> = {
      name,
      phone,
      gstin: req.data?.gstin?.trim().toUpperCase() || null,
      city: req.data?.city?.trim() || null,
      updatedAt: FieldValue.serverTimestamp(),
    };
    if (!req.data?.buyerId) Object.assign(data, { balancePaise: 0, createdAt: FieldValue.serverTimestamp(), createdBy: uid });
    await ref.set(data, { merge: true });
    return { buyerId: ref.id };
  },
);

interface SaleLine {
  grade: string;
  bags: number;
  netKg: number;
  ratePerQuintalPaise: number;
}

export function saleTotals(lines: SaleLine[]) {
  if (!Array.isArray(lines) || lines.length === 0) throw new HttpsError('invalid-argument', 'Add at least one line.');
  const out = lines.map((l, i) => {
    if (!l.grade || !(l.netKg > 0) || !Number.isInteger(l.bags) || l.bags < 0 || !Number.isInteger(l.ratePerQuintalPaise) || l.ratePerQuintalPaise <= 0) {
      throw new HttpsError('invalid-argument', `Line ${i + 1} is incomplete.`);
    }
    const netGrams = Math.round(l.netKg * 1000);
    return { ...l, netGrams, amountPaise: Math.round((netGrams * l.ratePerQuintalPaise) / 100_000) };
  });
  return { lines: out, amountPaise: out.reduce((s, l) => s + l.amountPaise, 0) };
}

/** Sell produce from the godown to a buyer: reduces stock, adds to what the buyer owes. */
export const recordSale = onCall<{ mandiId: string; buyerId: string; cropId: string; lines: SaleLine[]; clientSaleId: string }>(
  CALLABLE,
  async (req) => {
    const uid = requireAuth(req);
    const mandiId = requireString(req.data?.mandiId, 'mandiId', 64);
    const buyerId = requireString(req.data?.buyerId, 'buyerId', 64);
    const cropId = requireString(req.data?.cropId, 'cropId', 40);
    const clientSaleId = requireString(req.data?.clientSaleId, 'clientSaleId', 64);
    await requireMember(mandiId, uid, { roles: ['owner', 'manager'] });
    await requirePremium(mandiId);
    const { lines, amountPaise } = saleTotals(req.data?.lines);

    const db = getFirestore();
    const mandiRef = db.doc(`mandis/${mandiId}`);
    const saleRef = mandiRef.collection('sales').doc(clientSaleId);
    const buyerRef = mandiRef.collection('buyers').doc(buyerId);
    return db.runTransaction(async (tx) => {
      const [sale, buyer, ...stock] = await Promise.all([
        tx.get(saleRef),
        tx.get(buyerRef),
        ...lines.map((l) => tx.get(mandiRef.collection('stock').doc(`${cropId}__${l.grade}`))),
      ]);
      if (sale.exists) return { saleId: sale.id, amountPaise: sale.get('amountPaise') as number, duplicate: true };
      if (!buyer.exists) throw new HttpsError('not-found', 'Buyer not found.');
      lines.forEach((l, i) => {
        const have = (stock[i].get('netGrams') as number | undefined) ?? 0;
        if (have < l.netGrams) throw new HttpsError('failed-precondition', `NOT_ENOUGH_STOCK:${l.grade}`);
      });
      lines.forEach((l, i) => {
        tx.update(stock[i].ref, { bags: FieldValue.increment(-l.bags), netGrams: FieldValue.increment(-l.netGrams), updatedAt: FieldValue.serverTimestamp() });
      });
      const balanceAfterPaise = ((buyer.get('balancePaise') as number) ?? 0) + amountPaise;
      tx.update(buyerRef, { balancePaise: balanceAfterPaise, lastSaleAt: FieldValue.serverTimestamp() });
      tx.set(saleRef, { buyerId, buyerName: buyer.get('name'), cropId, lines, amountPaise, dayKey: istDayKey(Date.now()), createdBy: uid, createdAt: FieldValue.serverTimestamp() });
      return { saleId: saleRef.id, amountPaise, balanceAfterPaise, duplicate: false };
    });
  },
);

/** Money received from a buyer. */
export const recordBuyerPayment = onCall<{ mandiId: string; buyerId: string; amountPaise: number; mode: 'cash' | 'bank' | 'upi'; clientPaymentId: string; note?: string }>(
  CALLABLE,
  async (req) => {
    const uid = requireAuth(req);
    const mandiId = requireString(req.data?.mandiId, 'mandiId', 64);
    const buyerId = requireString(req.data?.buyerId, 'buyerId', 64);
    const clientPaymentId = requireString(req.data?.clientPaymentId, 'clientPaymentId', 64);
    const amountPaise = req.data?.amountPaise;
    const mode = req.data?.mode;
    if (!Number.isInteger(amountPaise) || amountPaise <= 0) throw new HttpsError('invalid-argument', 'Bad amount.');
    if (!['cash', 'bank', 'upi'].includes(mode)) throw new HttpsError('invalid-argument', 'Bad mode.');
    await requireMember(mandiId, uid, { roles: ['owner', 'manager'] });
    await requirePremium(mandiId);
    const db = getFirestore();
    const buyerRef = db.doc(`mandis/${mandiId}/buyers/${buyerId}`);
    const payRef = buyerRef.collection('payments').doc(clientPaymentId);
    return db.runTransaction(async (tx) => {
      const [pay, buyer] = await Promise.all([tx.get(payRef), tx.get(buyerRef)]);
      if (pay.exists) return { paymentId: pay.id, duplicate: true };
      if (!buyer.exists) throw new HttpsError('not-found', 'Buyer not found.');
      const balanceAfterPaise = ((buyer.get('balancePaise') as number) ?? 0) - amountPaise;
      tx.update(buyerRef, { balancePaise: balanceAfterPaise });
      tx.set(payRef, { mandiId, buyerId, amountPaise, mode, dayKey: istDayKey(Date.now()), note: req.data?.note?.slice(0, 200) ?? null, createdBy: uid, createdAt: FieldValue.serverTimestamp() });
      return { paymentId: payRef.id, balanceAfterPaise, duplicate: false };
    });
  },
);
