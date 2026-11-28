import { getAuth } from 'firebase-admin/auth';
import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import { onCall } from 'firebase-functions/v2/https';
import { requireAuth } from '../common/auth';
import { CALLABLE } from '../common/options';

export const DELETION_GRACE_DAYS = 30;

/**
 * In-app account deletion (required by the App Store and Google Play).
 * - Staff: membership removed.
 * - Farmer app user: link to their farmer records removed (the mandi's own khata stays with the mandi).
 * - Owner: the mandi is marked for deletion; its data is deleted after DELETION_GRACE_DAYS unless they
 *   contact support (protects against accidental loss of financial records).
 * The sign-in account and the user profile are deleted immediately.
 */
export const deleteAccount = onCall(CALLABLE, async (req) => {
  const uid = requireAuth(req);
  const db = getFirestore();
  const userRef = db.doc(`users/${uid}`);
  const user = await userRef.get();
  const mandiIds = (user.get('mandiIds') as string[] | undefined) ?? [];
  const links = (user.get('farmerLinks') as Array<{ mandiId: string; farmerId: string }> | undefined) ?? [];

  for (const mandiId of mandiIds) {
    const mandiRef = db.doc(`mandis/${mandiId}`);
    const member = await mandiRef.collection('members').doc(uid).get();
    if (!member.exists) continue;
    if (member.get('role') === 'owner') {
      await mandiRef.update({
        status: 'deletionRequested',
        deletionRequestedAt: FieldValue.serverTimestamp(),
        deleteAfter: Date.now() + DELETION_GRACE_DAYS * 86_400_000,
      });
    } else {
      await member.ref.delete();
      await mandiRef.update({ 'counts.staff': FieldValue.increment(-1) });
    }
  }
  for (const l of links) {
    await db.doc(`mandis/${l.mandiId}/farmerAccess/${uid}`).delete();
    await db.doc(`mandis/${l.mandiId}/farmers/${l.farmerId}`).update({ linkedUid: FieldValue.delete() }).catch(() => undefined);
  }
  await userRef.delete();
  await db.doc(`rateLimits/${uid}`).delete();
  await getAuth().deleteUser(uid);
  return { ok: true, mandiDeletionAfterDays: DELETION_GRACE_DAYS };
});
