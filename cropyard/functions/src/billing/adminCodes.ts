import { getFirestore } from 'firebase-admin/firestore';
import { HttpsError, onCall } from 'firebase-functions/v2/https';
import { requireAdmin, requireString } from '../common/auth';
import { CALLABLE, CODE_PEPPER } from '../common/options';
import { DAY_MS, PLANS, type PlanId } from '../config/plans';
import { generateCode, hashCode, parseCode } from './codes';

const REDEEM_WITHIN_DAYS = 180;

interface GenerateInput {
  plan: Exclude<PlanId, 'free'>;
  months: 1 | 12;
  count?: number;
  /** Amount actually received for EACH code, paise incl. GST. Defaults to the list price. */
  pricePaise?: number;
  issuedTo: { name: string; phone: string };
  payment: { utr: string; method: 'upi' | 'bank' | 'cash'; receivedOn: string };
  resellerId?: string;
  note?: string;
}

export function listPricePaise(plan: Exclude<PlanId, 'free'>, months: number): number {
  return months === 12 ? PLANS[plan].yearlyPaise : PLANS[plan].monthlyPaise * months;
}

/**
 * Atrivex admin: after confirming the payment reached the bank account, generate code(s).
 * Plain codes are returned ONCE (send them on WhatsApp); only hashes are stored.
 */
export const generateActivationCodes = onCall<GenerateInput>({ ...CALLABLE, secrets: [CODE_PEPPER] }, async (req) => {
  const adminUid = requireAdmin(req);
  const d = req.data ?? ({} as GenerateInput);
  if (d.plan !== 'basic' && d.plan !== 'premium') throw new HttpsError('invalid-argument', 'Bad plan.');
  if (d.months !== 1 && d.months !== 12) throw new HttpsError('invalid-argument', 'months must be 1 or 12.');
  const count = d.count ?? 1;
  if (!Number.isInteger(count) || count < 1 || count > 50) throw new HttpsError('invalid-argument', 'count 1–50.');
  const listPrice = listPricePaise(d.plan, d.months);
  const pricePaise = d.pricePaise ?? listPrice;
  if (!Number.isInteger(pricePaise) || pricePaise <= 0 || pricePaise > listPrice) {
    throw new HttpsError('invalid-argument', 'pricePaise must be > 0 and not above the list price.');
  }
  const issuedTo = { name: requireString(d.issuedTo?.name, 'issuedTo.name', 120), phone: requireString(d.issuedTo?.phone, 'issuedTo.phone', 20) };
  const payment = {
    utr: requireString(d.payment?.utr, 'payment.utr', 40),
    method: d.payment?.method ?? 'upi',
    receivedOn: requireString(d.payment?.receivedOn, 'payment.receivedOn', 10),
  };

  const db = getFirestore();
  const now = Date.now();
  const batch = db.batch();
  const codes: string[] = [];
  for (let i = 0; i < count; i++) {
    const code = generateCode(d.plan, d.months);
    codes.push(code);
    batch.create(db.doc(`activationCodes/${hashCode(code, CODE_PEPPER.value())}`), {
      plan: d.plan,
      months: d.months,
      status: 'issued',
      pricePaise,
      listPricePaise: listPrice,
      last4: code.slice(-4),
      issuedTo,
      payment,
      resellerId: d.resellerId ?? null,
      note: d.note?.slice(0, 300) ?? null,
      issuedAt: now,
      issuedBy: adminUid,
      redeemBy: now + REDEEM_WITHIN_DAYS * DAY_MS,
    });
  }
  await batch.commit(); // `create` fails on the astronomically unlikely hash collision instead of overwriting
  return { codes, redeemBy: now + REDEEM_WITHIN_DAYS * DAY_MS };
});

/** Atrivex admin: revoke a code that has not been redeemed (e.g. payment reversed). */
export const revokeActivationCode = onCall<{ code: string; reason: string }>(
  { ...CALLABLE, secrets: [CODE_PEPPER] },
  async (req) => {
    const adminUid = requireAdmin(req);
    const parsed = parseCode(requireString(req.data?.code, 'code', 40));
    const reason = requireString(req.data?.reason, 'reason', 300);
    if (!parsed) throw new HttpsError('invalid-argument', 'Not a valid code.');
    const db = getFirestore();
    const ref = db.doc(`activationCodes/${hashCode(parsed.code, CODE_PEPPER.value())}`);
    await db.runTransaction(async (tx) => {
      const snap = await tx.get(ref);
      if (!snap.exists) throw new HttpsError('not-found', 'Code not found.');
      if (snap.get('status') !== 'issued') throw new HttpsError('failed-precondition', `Code is ${snap.get('status')}.`);
      tx.update(ref, { status: 'revoked', revokedAt: Date.now(), revokedBy: adminUid, revokeReason: reason });
    });
    return { ok: true };
  },
);
