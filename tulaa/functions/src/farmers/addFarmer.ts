import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import { HttpsError, onCall } from 'firebase-functions/v2/https';
import { requireAuth, requireMember, requireString } from '../common/auth';
import { CALLABLE } from '../common/options';
import { effectivePlan, limitsFor, type SubscriptionState } from '../config/plans';

interface AddInput {
  mandiId: string;
  name: string;
  phone: string;
  village?: string;
  locale?: 'kn' | 'hi' | 'en' | 'ta' | 'te';
  /** How the farmer consented to their data being stored (DPDP). */
  consentMethod: 'otp' | 'signature';
}

/** Indian mobile: 10 digits starting 6–9, optional +91 / 0 prefix. Returns +91XXXXXXXXXX. */
export function normalizeIndianMobile(input: string): string | null {
  const digits = (input ?? '').replace(/[^\d]/g, '').replace(/^(91|0)(?=\d{10}$)/, '');
  return /^[6-9]\d{9}$/.test(digits) ? `+91${digits}` : null;
}

/** Adds a farmer, enforcing the plan's active-farmer limit on the server. */
export const addFarmer = onCall<AddInput>(CALLABLE, async (req) => {
  const uid = requireAuth(req);
  const d = req.data ?? ({} as AddInput);
  const mandiId = requireString(d.mandiId, 'mandiId', 64);
  const name = requireString(d.name, 'name', 120);
  const phone = normalizeIndianMobile(d.phone);
  if (!phone) throw new HttpsError('invalid-argument', 'Enter a valid 10-digit mobile number.');
  if (d.consentMethod !== 'otp' && d.consentMethod !== 'signature') {
    throw new HttpsError('invalid-argument', 'Farmer consent is required.');
  }
  await requireMember(mandiId, uid);

  const db = getFirestore();
  const mandiRef = db.doc(`mandis/${mandiId}`);
  const farmerRef = mandiRef.collection('farmers').doc();

  await db.runTransaction(async (tx) => {
    const mandi = await tx.get(mandiRef);
    if (!mandi.exists) throw new HttpsError('not-found', 'Mandi not found.');
    const sub = mandi.get('subscription') as SubscriptionState;
    const now = Date.now();
    const { mode } = effectivePlan(sub, now);
    if (mode === 'readOnly') throw new HttpsError('failed-precondition', 'PLAN_EXPIRED');
    const limit = limitsFor(sub, now).activeFarmers;
    const active = (mandi.get('counts.activeFarmers') as number) ?? 0;
    if (active >= limit) throw new HttpsError('resource-exhausted', `FARMER_LIMIT:${limit}`);

    const dup = await tx.get(mandiRef.collection('farmers').where('phone', '==', phone).limit(1));
    if (!dup.empty) throw new HttpsError('already-exists', 'A farmer with this mobile number already exists.');

    tx.set(farmerRef, {
      name,
      phone,
      village: d.village?.trim() ?? null,
      locale: d.locale ?? null,
      ids: [],
      consent: { at: FieldValue.serverTimestamp(), method: d.consentMethod, by: uid, version: 1 },
      balancePaise: 0,
      status: 'active',
      createdBy: uid,
      createdAt: FieldValue.serverTimestamp(),
    });
    tx.update(mandiRef, { 'counts.activeFarmers': FieldValue.increment(1) });
  });

  return { farmerId: farmerRef.id };
});

interface StatusInput {
  mandiId: string;
  farmerId: string;
  status: 'active' | 'archived';
}

/** Archive a settled farmer (frees a plan slot) or reactivate one (needs a free slot). */
export const setFarmerStatus = onCall<StatusInput>(CALLABLE, async (req) => {
  const uid = requireAuth(req);
  const { mandiId, farmerId, status } = req.data ?? ({} as StatusInput);
  requireString(mandiId, 'mandiId', 64);
  requireString(farmerId, 'farmerId', 64);
  if (status !== 'active' && status !== 'archived') throw new HttpsError('invalid-argument', 'Bad status.');
  await requireMember(mandiId, uid, { roles: ['owner', 'manager'] });

  const db = getFirestore();
  const mandiRef = db.doc(`mandis/${mandiId}`);
  const farmerRef = mandiRef.collection('farmers').doc(farmerId);
  await db.runTransaction(async (tx) => {
    const [mandi, farmer] = await Promise.all([tx.get(mandiRef), tx.get(farmerRef)]);
    if (!mandi.exists || !farmer.exists) throw new HttpsError('not-found', 'Not found.');
    if (farmer.get('status') === status) return;
    if (status === 'active') {
      const sub = mandi.get('subscription') as SubscriptionState;
      const limit = limitsFor(sub, Date.now()).activeFarmers;
      if (((mandi.get('counts.activeFarmers') as number) ?? 0) >= limit) {
        throw new HttpsError('resource-exhausted', `FARMER_LIMIT:${limit}`);
      }
    }
    tx.update(farmerRef, { status, statusChangedAt: FieldValue.serverTimestamp(), statusChangedBy: uid });
    tx.update(mandiRef, { 'counts.activeFarmers': FieldValue.increment(status === 'active' ? 1 : -1) });
  });
  return { ok: true };
});
