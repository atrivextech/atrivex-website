import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import { HttpsError, onCall } from 'firebase-functions/v2/https';
import { requireAuth, requireString } from '../common/auth';
import { CALLABLE } from '../common/options';
import { DAY_MS, TRIAL_DAYS } from '../config/plans';
import { stateCodeFromGstin } from '../config/gst';

interface Input {
  name: string;
  village?: string;
  district: string;
  state: string;
  /** GST state code, e.g. "29" for Karnataka. */
  stateCode: string;
  gstin?: string;
  cropId: string;
  locale?: 'kn' | 'hi' | 'en' | 'ta' | 'te';
}

const LOCALES = ['kn', 'hi', 'en', 'ta', 'te'];

/**
 * Creates a mandi with the caller as owner and a 30-day Premium trial.
 * Subscription and counts can only be written by the server, so creation goes through here.
 */
export const createMandi = onCall<Input>(CALLABLE, async (req) => {
  const uid = requireAuth(req);
  const d = req.data ?? ({} as Input);
  const name = requireString(d.name, 'name', 120);
  const district = requireString(d.district, 'district', 80);
  const state = requireString(d.state, 'state', 80);
  const cropId = requireString(d.cropId, 'cropId', 40);
  const stateCode = requireString(d.stateCode, 'stateCode', 2);
  if (!/^\d{2}$/.test(stateCode)) throw new HttpsError('invalid-argument', 'stateCode must be 2 digits.');
  const gstin = d.gstin?.trim().toUpperCase() || null;
  if (gstin && stateCodeFromGstin(gstin) === null) throw new HttpsError('invalid-argument', 'GSTIN looks invalid.');

  const db = getFirestore();
  const template = await db.doc(`cropTemplates/${cropId}`).get();
  if (!template.exists) throw new HttpsError('not-found', `Unknown crop: ${cropId}`);

  const owned = await db.collection('mandis').where('ownerUid', '==', uid).limit(1).get();
  if (!owned.empty) {
    throw new HttpsError('already-exists', 'You already own a mandi. Multiple branches are an Enterprise feature.');
  }

  const now = Date.now();
  const mandiRef = db.collection('mandis').doc();
  const batch = db.batch();
  batch.set(mandiRef, {
    name,
    ownerUid: uid,
    village: d.village?.trim() ?? null,
    district,
    state,
    stateCode,
    gstin,
    crops: [cropId],
    subscription: { plan: 'free', validUntil: null, trialEndsAt: now + TRIAL_DAYS * DAY_MS, addOns: {} },
    counts: { activeFarmers: 0, staff: 0, courtCases: 0 },
    settings: {
      interest: { mode: 'simple', rateBpsPerMonth: 100, graceDays: 0 },
      deductions: [],
      billLanguage: 'farmer',
      dayCloseEnabled: false,
      locale: LOCALES.includes(d.locale ?? '') ? d.locale : 'kn',
    },
    createdAt: FieldValue.serverTimestamp(),
  });
  batch.set(mandiRef.collection('members').doc(uid), {
    role: 'owner',
    permissions: { viewIds: true, viewCases: true, editInterest: true, closeDay: true, exportData: true },
    addedAt: FieldValue.serverTimestamp(),
  });
  batch.set(db.doc(`users/${uid}`), { mandiIds: FieldValue.arrayUnion(mandiRef.id) }, { merge: true });
  await batch.commit();
  return { mandiId: mandiRef.id, trialEndsAt: now + TRIAL_DAYS * DAY_MS };
});
