import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, it } from 'node:test';
import { assertFails, assertSucceeds, initializeTestEnvironment } from '@firebase/rules-unit-testing';
import { doc, getDoc, setDoc, updateDoc, deleteDoc, collection, query, where, getDocs } from 'firebase/firestore';

const RULES = process.env.RULES_PATH ?? new URL("../firestore.rules", import.meta.url).pathname;
let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-mandi',
    firestore: { rules: readFileSync(RULES, 'utf8'), host: '127.0.0.1', port: 8085 },
  });
});
after(async () => env?.cleanup());

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'mandis/m1'), { name: 'Sagar Traders', ownerUid: 'owner', subscription: { plan: 'basic', validUntil: Date.now() + 86400000 }, counts: { activeFarmers: 1, courtCases: 1 } });
    await setDoc(doc(db, 'mandis/free1'), { name: 'Free Mandi', ownerUid: 'fo', subscription: { plan: 'free', trialEndsAt: null }, counts: { courtCases: 0 } });
    await setDoc(doc(db, 'mandis/free1/members/fo'), { role: 'owner' });
    await setDoc(doc(db, 'mandis/trial1'), { name: 'Trial Mandi', ownerUid: 'to', subscription: { plan: 'free', trialEndsAt: Date.now() + 86400000 }, counts: { courtCases: 9 } });
    await setDoc(doc(db, 'mandis/trial1/members/to'), { role: 'owner' });
    await setDoc(doc(db, 'invites/m1_919845012345'), { mandiId: 'm1', phone: '+919845012345', status: 'pending' });
    await setDoc(doc(db, 'mandis/m1/members/owner'), { role: 'owner' });
    await setDoc(doc(db, 'mandis/m1/members/staff'), { role: 'staff', permissions: { viewIds: false, viewCases: false } });
    await setDoc(doc(db, 'mandis/m1/members/clerk'), { role: 'staff', permissions: { viewCases: true, closeDay: true, viewIds: true } });
    await setDoc(doc(db, 'mandis/m1/farmers/f1'), { name: 'Ramesh', balancePaise: 500000, status: 'active' });
    await setDoc(doc(db, 'mandis/m1/farmers/f2'), { name: 'Suresh', balancePaise: 0, status: 'active' });
    await setDoc(doc(db, 'mandis/m1/farmerAccess/farmerUser'), { farmerId: 'f1' });
    await setDoc(doc(db, 'mandis/m1/ledger/e1'), { farmerId: 'f1', amountPaise: 500000, direction: 'debit' });
    await setDoc(doc(db, 'mandis/m1/ledger/e2'), { farmerId: 'f2', amountPaise: 1000, direction: 'debit' });
    await setDoc(doc(db, 'mandis/m1/courtCases/c1'), { farmerId: 'f1', status: 'open' });
    await setDoc(doc(db, 'mandis/m1/deliveries/d1'), { farmerId: 'f1', createdBy: 'staff', settlementEntryId: 'e9' });
    await setDoc(doc(db, 'prices/2026-11-28/markets/sagar'), { items: [] });
    await setDoc(doc(db, 'activationCodes/abc'), { status: 'issued' });
    await setDoc(doc(db, 'invoices/i1'), { buyer: { mandiId: 'm1' } });
  });
});

const as = (uid, claims) => env.authenticatedContext(uid, claims).firestore();

describe('mandi access', () => {
  it('members read, outsiders cannot', async () => {
    await assertSucceeds(getDoc(doc(as('staff'), 'mandis/m1')));
    await assertFails(getDoc(doc(as('stranger'), 'mandis/m1')));
    await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), 'mandis/m1')));
  });
  it('owner edits profile but never the subscription; staff cannot edit', async () => {
    await assertSucceeds(updateDoc(doc(as('owner'), 'mandis/m1'), { name: 'New', updatedBy: 'owner' }));
    await assertFails(updateDoc(doc(as('owner'), 'mandis/m1'), { 'subscription.plan': 'premium', updatedBy: 'owner' }));
    await assertFails(updateDoc(doc(as('owner'), 'mandis/m1'), { 'counts.activeFarmers': 0, updatedBy: 'owner' }));
    await assertFails(updateDoc(doc(as('staff'), 'mandis/m1'), { name: 'Hack', updatedBy: 'staff' }));
  });
  it('nobody creates mandis or members from the app', async () => {
    await assertFails(setDoc(doc(as('owner'), 'mandis/m2'), { ownerUid: 'owner' }));
    await assertFails(setDoc(doc(as('owner'), 'mandis/m1/members/x'), { role: 'owner' }));
  });
});

describe('money', () => {
  it('ledger is read-only for clients', async () => {
    await assertSucceeds(getDoc(doc(as('staff'), 'mandis/m1/ledger/e1')));
    await assertFails(setDoc(doc(as('owner'), 'mandis/m1/ledger/x'), { farmerId: 'f1', amountPaise: 1 }));
    await assertFails(updateDoc(doc(as('owner'), 'mandis/m1/ledger/e1'), { amountPaise: 1 }));
    await assertFails(deleteDoc(doc(as('owner'), 'mandis/m1/ledger/e1')));
  });
  it('farmer balance cannot be changed by the app', async () => {
    await assertSucceeds(updateDoc(doc(as('staff'), 'mandis/m1/farmers/f1'), { name: 'Ramesh K', updatedBy: 'staff' }));
    await assertFails(updateDoc(doc(as('owner'), 'mandis/m1/farmers/f1'), { balancePaise: 0, updatedBy: 'owner' }));
    await assertFails(updateDoc(doc(as('owner'), 'mandis/m1/farmers/f1'), { status: 'archived', updatedBy: 'owner' }));
    await assertFails(setDoc(doc(as('owner'), 'mandis/m1/farmers/f9'), { name: 'X', balancePaise: 0 }));
  });
  it('ID cards need viewIds', async () => {
    await assertFails(updateDoc(doc(as('staff'), 'mandis/m1/farmers/f1'), { ids: [{ last4: '1234' }], updatedBy: 'staff' }));
    await assertSucceeds(updateDoc(doc(as('clerk'), 'mandis/m1/farmers/f1'), { ids: [{ last4: '1234' }], updatedBy: 'clerk' }));
  });
  it('settled deliveries are locked', async () => {
    await assertFails(updateDoc(doc(as('owner'), 'mandis/m1/deliveries/d1'), { lines: [], updatedBy: 'owner' }));
    await assertSucceeds(setDoc(doc(as('staff'), 'mandis/m1/deliveries/d2'), { farmerId: 'f1', createdBy: 'staff' }));
    await assertFails(setDoc(doc(as('staff'), 'mandis/m1/deliveries/d3'), { farmerId: 'f1', createdBy: 'staff', settlementEntryId: 'x' }));
  });
});

describe('farmer app', () => {
  it('a linked farmer reads only their own account', async () => {
    const db = as('farmerUser');
    await assertSucceeds(getDoc(doc(db, 'mandis/m1/farmers/f1')));
    await assertFails(getDoc(doc(db, 'mandis/m1/farmers/f2')));
    await assertSucceeds(getDoc(doc(db, 'mandis/m1/ledger/e1')));
    await assertFails(getDoc(doc(db, 'mandis/m1/ledger/e2')));
    await assertSucceeds(getDocs(query(collection(db, 'mandis/m1/ledger'), where('farmerId', '==', 'f1'))));
    await assertFails(getDocs(collection(db, 'mandis/m1/ledger')));
    await assertFails(getDoc(doc(db, 'mandis/m1')));
  });
});

describe('legal and day close', () => {
  it('court cases need viewCases', async () => {
    await assertFails(getDoc(doc(as('staff'), 'mandis/m1/courtCases/c1')));
    await assertSucceeds(getDoc(doc(as('clerk'), 'mandis/m1/courtCases/c1')));
    await assertSucceeds(getDoc(doc(as('owner'), 'mandis/m1/courtCases/c1')));
    await assertFails(deleteDoc(doc(as('clerk'), 'mandis/m1/courtCases/c1')));
  });
  it('a closed day is written only by the server and stays closed', async () => {
    await assertFails(setDoc(doc(as('clerk'), 'mandis/m1/dayClose/2026-11-28'), { closedBy: 'clerk' }));
    await assertFails(setDoc(doc(as('owner'), 'mandis/m1/dayClose/2026-11-28'), { closedBy: 'owner' }));
    await assertSucceeds(getDoc(doc(as('staff'), 'mandis/m1/dayClose/2026-11-28')));
  });
});

describe('plan limits in rules', () => {
  it('free plan cannot add cheques, cases or expenses; paid plan can', async () => {
    await assertFails(setDoc(doc(as('fo'), 'mandis/free1/cheques/x'), { number: '1' }));
    await assertFails(setDoc(doc(as('fo'), 'mandis/free1/courtCases/x'), { status: 'open' }));
    await assertFails(setDoc(doc(as('fo'), 'mandis/free1/expenses/x'), { createdBy: 'fo' }));
    await assertSucceeds(setDoc(doc(as('owner'), 'mandis/m1/cheques/x'), { number: '1' }));
    await assertSucceeds(setDoc(doc(as('owner'), 'mandis/m1/expenses/x'), { createdBy: 'owner' }));
  });
  it('Basic allows up to 5 open court cases; trial (Premium) is unlimited', async () => {
    await assertSucceeds(setDoc(doc(as('owner'), 'mandis/m1/courtCases/c2'), { status: 'open' }));
    await env.withSecurityRulesDisabled((ctx) => updateDoc(doc(ctx.firestore(), 'mandis/m1'), { 'counts.courtCases': 5 }));
    await assertFails(setDoc(doc(as('owner'), 'mandis/m1/courtCases/c3'), { status: 'open' }));
    await assertSucceeds(setDoc(doc(as('to'), 'mandis/trial1/courtCases/c1'), { status: 'open' }));
  });
  it('rate broadcast needs Premium', async () => {
    await assertFails(setDoc(doc(as('owner'), 'mandis/m1/rateBroadcasts/r1'), { createdBy: 'owner' }));
    await assertSucceeds(setDoc(doc(as('to'), 'mandis/trial1/rateBroadcasts/r1'), { createdBy: 'to' }));
  });
  it('invites: owner can read, nobody writes', async () => {
    await assertSucceeds(getDoc(doc(as('owner'), 'invites/m1_919845012345')));
    await assertFails(getDoc(doc(as('staff'), 'invites/m1_919845012345')));
    await assertFails(setDoc(doc(as('owner'), 'invites/m1_x'), { mandiId: 'm1' }));
  });
});

describe('users, prices, billing', () => {
  it('users write only their own allowed fields', async () => {
    await assertSucceeds(setDoc(doc(as('u1'), 'users/u1'), { name: 'A', locale: 'kn' }));
    await assertFails(setDoc(doc(as('u1'), 'users/u1'), { name: 'A', locale: 'fr' }));
    await assertFails(setDoc(doc(as('u1'), 'users/u1'), { name: 'A', admin: true }));
    await assertFails(setDoc(doc(as('u1'), 'users/u2'), { name: 'A' }));
    await env.withSecurityRulesDisabled((ctx) => setDoc(doc(ctx.firestore(), 'users/u3'), { name: 'B', mandiIds: ['m1'] }));
    await assertSucceeds(updateDoc(doc(as('u3'), 'users/u3'), { locale: 'te' }));
    await assertFails(updateDoc(doc(as('u3'), 'users/u3'), { mandiIds: ['m1', 'evil'] }));
  });
  it('prices are readable when signed in, never writable', async () => {
    await assertSucceeds(getDoc(doc(as('anyone'), 'prices/2026-11-28/markets/sagar')));
    await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), 'prices/2026-11-28/markets/sagar')));
    await assertFails(setDoc(doc(as('owner'), 'prices/2026-11-28/markets/sagar'), { items: [] }));
  });
  it('activation codes: admins only; invoices: the mandi owner', async () => {
    await assertFails(getDoc(doc(as('owner'), 'activationCodes/abc')));
    await assertSucceeds(getDoc(doc(as('atrivex', { admin: true }), 'activationCodes/abc')));
    await assertFails(setDoc(doc(as('atrivex', { admin: true }), 'activationCodes/new'), { status: 'issued' }));
    await assertSucceeds(getDoc(doc(as('owner'), 'invoices/i1')));
    await assertFails(getDoc(doc(as('staff'), 'invoices/i1')));
  });
});
