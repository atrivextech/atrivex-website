import { getFirestore } from 'firebase-admin/firestore';
import { HttpsError, type CallableRequest } from 'firebase-functions/v2/https';

export type Role = 'owner' | 'manager' | 'staff';
export type Permission = 'viewIds' | 'viewCases' | 'editInterest' | 'closeDay' | 'exportData';

export interface Member {
  role: Role;
  permissions?: Partial<Record<Permission, boolean>>;
}

export function requireAuth(req: CallableRequest<unknown>): string {
  const uid = req.auth?.uid;
  if (!uid) throw new HttpsError('unauthenticated', 'Sign in first.');
  return uid;
}

export function requireAdmin(req: CallableRequest<unknown>): string {
  const uid = requireAuth(req);
  if (req.auth?.token?.admin !== true) throw new HttpsError('permission-denied', 'Atrivex admins only.');
  return uid;
}

export function requireString(value: unknown, field: string, max = 200): string {
  if (typeof value !== 'string' || !value.trim()) throw new HttpsError('invalid-argument', `${field} is required.`);
  if (value.length > max) throw new HttpsError('invalid-argument', `${field} is too long.`);
  return value.trim();
}

/** Loads the caller's membership in a mandi and checks role / permission. Owners have every permission. */
export async function requireMember(
  mandiId: string,
  uid: string,
  opts: { roles?: Role[]; permission?: Permission } = {},
): Promise<Member> {
  const snap = await getFirestore().doc(`mandis/${mandiId}/members/${uid}`).get();
  if (!snap.exists) throw new HttpsError('permission-denied', 'You are not a member of this mandi.');
  const member = snap.data() as Member;
  if (opts.roles && !opts.roles.includes(member.role)) {
    throw new HttpsError('permission-denied', 'Your role cannot do this.');
  }
  if (opts.permission && member.role !== 'owner' && member.permissions?.[opts.permission] !== true) {
    throw new HttpsError('permission-denied', `Missing permission: ${opts.permission}.`);
  }
  return member;
}
