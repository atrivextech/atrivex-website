import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import { HttpsError, onCall } from 'firebase-functions/v2/https';
import { requireAuth, requireMember, requireString, type Permission } from '../common/auth';
import { CALLABLE } from '../common/options';
import { limitsFor, type SubscriptionState } from '../config/plans';
import { normalizeIndianMobile } from '../farmers/addFarmer';

const PERMISSIONS: Permission[] = ['viewIds', 'viewCases', 'editInterest', 'closeDay', 'exportData'];

interface InviteInput {
  mandiId: string;
  phone: string;
  name: string;
  role: 'manager' | 'staff';
  permissions?: Partial<Record<Permission, boolean>>;
}

/** Owner invites a staff member by mobile number. They join when they sign in with that number. */
export const inviteStaff = onCall<InviteInput>(CALLABLE, async (req) => {
  const uid = requireAuth(req);
  const d = req.data ?? ({} as InviteInput);
  const mandiId = requireString(d.mandiId, 'mandiId', 64);
  const name = requireString(d.name, 'name', 120);
  const phone = normalizeIndianMobile(d.phone);
  if (!phone) throw new HttpsError('invalid-argument', 'Enter a valid 10-digit mobile number.');
  if (d.role !== 'manager' && d.role !== 'staff') throw new HttpsError('invalid-argument', 'Bad role.');
  await requireMember(mandiId, uid, { roles: ['owner'] });
  const permissions = Object.fromEntries(PERMISSIONS.map((p) => [p, d.permissions?.[p] === true]));

  const db = getFirestore();
  const mandiRef = db.doc(`mandis/${mandiId}`);
  const inviteRef = db.doc(`invites/${mandiId}_${phone.slice(1)}`);
  await db.runTransaction(async (tx) => {
    const [mandi, pending] = await Promise.all([
      tx.get(mandiRef),
      tx.get(db.collection('invites').where('mandiId', '==', mandiId).where('status', '==', 'pending')),
    ]);
    if (!mandi.exists) throw new HttpsError('not-found', 'Mandi not found.');
    const limit = limitsFor(mandi.get('subscription') as SubscriptionState, Date.now()).staff;
    const used = ((mandi.get('counts.staff') as number) ?? 0) + pending.docs.filter((x) => x.id !== inviteRef.id).length;
    if (used >= limit) throw new HttpsError('resource-exhausted', `STAFF_LIMIT:${limit}`);
    tx.set(inviteRef, {
      mandiId,
      mandiName: mandi.get('name'),
      phone,
      name,
      role: d.role,
      permissions,
      status: 'pending',
      invitedBy: uid,
      invitedAt: FieldValue.serverTimestamp(),
    });
  });
  return { inviteId: inviteRef.id };
});

/** Owner removes a staff member or cancels an invite. */
export const removeStaff = onCall<{ mandiId: string; uid?: string; inviteId?: string }>(CALLABLE, async (req) => {
  const callerUid = requireAuth(req);
  const mandiId = requireString(req.data?.mandiId, 'mandiId', 64);
  await requireMember(mandiId, callerUid, { roles: ['owner'] });
  const db = getFirestore();
  if (req.data?.inviteId) {
    const ref = db.doc(`invites/${req.data.inviteId}`);
    const snap = await ref.get();
    if (snap.exists && snap.get('mandiId') === mandiId && snap.get('status') === 'pending') await ref.update({ status: 'cancelled' });
    return { ok: true };
  }
  const target = requireString(req.data?.uid, 'uid', 128);
  if (target === callerUid) throw new HttpsError('failed-precondition', 'The owner cannot be removed.');
  const memberRef = db.doc(`mandis/${mandiId}/members/${target}`);
  await db.runTransaction(async (tx) => {
    const m = await tx.get(memberRef);
    if (!m.exists) return;
    if (m.get('role') === 'owner') throw new HttpsError('failed-precondition', 'The owner cannot be removed.');
    tx.delete(memberRef);
    tx.update(db.doc(`mandis/${mandiId}`), { 'counts.staff': FieldValue.increment(-1) });
    tx.set(db.doc(`users/${target}`), { mandiIds: FieldValue.arrayRemove(mandiId) }, { merge: true });
  });
  return { ok: true };
});

/**
 * Called by the app right after sign-in. Using the verified phone number on the account it:
 *  - accepts pending staff invites (creates the membership)
 *  - links the user to every mandi where they are registered as a farmer (farmer app access)
 */
export const claimAccess = onCall(CALLABLE, async (req) => {
  const uid = requireAuth(req);
  const phone = req.auth?.token?.phone_number as string | undefined;
  const db = getFirestore();
  const userRef = db.doc(`users/${uid}`);
  if (!phone) return { mandiIds: [], farmerLinks: [] };

  const invites = await db.collection('invites').where('phone', '==', phone).where('status', '==', 'pending').get();
  for (const inv of invites.docs) {
    const mandiId = inv.get('mandiId') as string;
    const mandiRef = db.doc(`mandis/${mandiId}`);
    await db.runTransaction(async (tx) => {
      const [fresh, mandi, member] = await Promise.all([tx.get(inv.ref), tx.get(mandiRef), tx.get(mandiRef.collection('members').doc(uid))]);
      if (!fresh.exists || fresh.get('status') !== 'pending' || !mandi.exists) return;
      if (!member.exists) {
        tx.set(member.ref, { role: fresh.get('role'), permissions: fresh.get('permissions'), name: fresh.get('name'), phone, addedAt: FieldValue.serverTimestamp() });
        tx.update(mandiRef, { 'counts.staff': FieldValue.increment(1) });
      }
      tx.update(inv.ref, { status: 'accepted', acceptedBy: uid, acceptedAt: FieldValue.serverTimestamp() });
      tx.set(userRef, { mandiIds: FieldValue.arrayUnion(mandiId) }, { merge: true });
    });
  }

  const farmers = await db.collectionGroup('farmers').where('phone', '==', phone).get();
  const farmerLinks: Array<{ mandiId: string; farmerId: string; mandiName: string }> = [];
  for (const f of farmers.docs) {
    const mandiRef = f.ref.parent.parent!;
    const mandi = await mandiRef.get();
    const link = { mandiId: mandiRef.id, farmerId: f.id, mandiName: (mandi.get('name') as string) ?? '' };
    farmerLinks.push(link);
    const batch = db.batch();
    batch.set(mandiRef.collection('farmerAccess').doc(uid), { farmerId: f.id, linkedAt: FieldValue.serverTimestamp() });
    batch.update(f.ref, { linkedUid: uid });
    batch.set(userRef, { farmerLinks: FieldValue.arrayUnion(link) }, { merge: true });
    await batch.commit();
  }

  const user = await userRef.get();
  return { mandiIds: (user.get('mandiIds') as string[]) ?? [], farmerLinks };
});
