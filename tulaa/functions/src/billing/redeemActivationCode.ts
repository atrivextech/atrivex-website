import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import { HttpsError, onCall } from 'firebase-functions/v2/https';
import { requireAuth, requireMember, requireString } from '../common/auth';
import { CALLABLE, CODE_PEPPER } from '../common/options';
import { SELLER } from '../config/brand';
import { gstFromInclusive, stateCodeFromGstin } from '../config/gst';
import type { SubscriptionState } from '../config/plans';
import { hashCode, parseCode } from './codes';
import { financialYear, invoiceNumber } from './invoice';
import { SubscriptionError, applyCode } from './subscription';

interface Input {
  mandiId: string;
  code: string;
}

const MAX_ATTEMPTS_PER_HOUR = 5;
const HOUR_MS = 60 * 60 * 1000;

/** Records a failed attempt and throws if the caller is over the hourly limit. */
async function checkRateLimit(uid: string, failed: boolean): Promise<void> {
  const db = getFirestore();
  const ref = db.doc(`rateLimits/${uid}`);
  const now = Date.now();
  await db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    const recent = ((snap.get('codeFailures') as number[] | undefined) ?? []).filter((t) => now - t < HOUR_MS);
    if (recent.length >= MAX_ATTEMPTS_PER_HOUR) {
      throw new HttpsError('resource-exhausted', 'Too many wrong codes. Try again in an hour.');
    }
    if (failed) tx.set(ref, { codeFailures: [...recent, now] }, { merge: true });
  });
}

/**
 * Owner enters an activation code bought from Atrivex (paid by UPI/bank to the Atrivex account).
 * One transaction: validate the code, mark it used, extend the subscription, create the GST invoice.
 */
export const redeemActivationCode = onCall<Input>({ ...CALLABLE, secrets: [CODE_PEPPER] }, async (req) => {
  const uid = requireAuth(req);
  const mandiId = requireString(req.data?.mandiId, 'mandiId', 64);
  const raw = requireString(req.data?.code, 'code', 40);
  await requireMember(mandiId, uid, { roles: ['owner'] });
  await checkRateLimit(uid, false);

  const parsed = parseCode(raw);
  if (!parsed) {
    await checkRateLimit(uid, true);
    throw new HttpsError('invalid-argument', 'CODE_INVALID');
  }

  const db = getFirestore();
  const codeRef = db.doc(`activationCodes/${hashCode(parsed.code, CODE_PEPPER.value())}`);
  const mandiRef = db.doc(`mandis/${mandiId}`);
  const now = Date.now();
  const fy = financialYear(now);
  const counterRef = db.doc(`counters/invoices_${fy}`);
  const invoiceRef = db.collection('invoices').doc();

  try {
    const result = await db.runTransaction(async (tx) => {
      const [code, mandi, counter] = await Promise.all([tx.get(codeRef), tx.get(mandiRef), tx.get(counterRef)]);
      if (!code.exists) throw new HttpsError('not-found', 'CODE_INVALID');
      if (code.get('status') === 'redeemed') throw new HttpsError('failed-precondition', 'CODE_ALREADY_USED');
      if (code.get('status') !== 'issued') throw new HttpsError('failed-precondition', 'CODE_REVOKED');
      if ((code.get('redeemBy') as number) < now) throw new HttpsError('failed-precondition', 'CODE_EXPIRED');
      if (!mandi.exists) throw new HttpsError('not-found', 'Mandi not found.');

      const current = mandi.get('subscription') as SubscriptionState;
      const next = applyCode(current, parsed.plan, parsed.months, now);

      const gstin = (mandi.get('gstin') as string | null) ?? null;
      const buyerState = stateCodeFromGstin(gstin) ?? (mandi.get('stateCode') as string | null);
      const gst = gstFromInclusive(code.get('pricePaise') as number, buyerState);
      const seq = ((counter.get('next') as number | undefined) ?? 1);

      tx.update(mandiRef, { subscription: next, 'subscriptionUpdatedAt': FieldValue.serverTimestamp() });
      tx.update(codeRef, { status: 'redeemed', redeemedAt: now, redeemedBy: uid, mandiId, invoiceId: invoiceRef.id });
      tx.set(counterRef, { next: seq + 1 }, { merge: true });
      tx.set(invoiceRef, {
        number: invoiceNumber(fy, seq),
        financialYear: fy,
        issuedAt: now,
        seller: { name: SELLER.legalName, gstin: SELLER.gstin, address: SELLER.address, stateCode: SELLER.stateCode },
        buyer: { mandiId, name: mandi.get('name'), gstin, stateCode: buyerState },
        placeOfSupply: buyerState,
        sac: SELLER.sac,
        item: { plan: parsed.plan, months: parsed.months, description: `${parsed.plan} plan — ${parsed.months} month(s)` },
        ...gst,
        codeLast4: parsed.code.slice(-4),
      });
      return { plan: next.plan, validUntil: next.validUntil, invoiceId: invoiceRef.id };
    });
    return result;
  } catch (e) {
    if (e instanceof SubscriptionError) throw new HttpsError('failed-precondition', 'PREMIUM_ACTIVE');
    if (e instanceof HttpsError && e.message === 'CODE_INVALID') await checkRateLimit(uid, true).catch(() => undefined);
    throw e;
  }
});
