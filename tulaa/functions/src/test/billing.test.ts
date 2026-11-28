import { strict as assert } from 'node:assert';
import { describe, it } from 'node:test';
import { CODE_ALPHABET, generateCode, hashCode, parseCode } from '../billing/codes';
import { financialYear, invoiceNumber } from '../billing/invoice';
import { SubscriptionError, addMonths, applyCode } from '../billing/subscription';
import { listPricePaise } from '../billing/adminCodes';
import { gstFromInclusive, stateCodeFromGstin } from '../config/gst';
import { DAY_MS, effectivePlan, limitsFor } from '../config/plans';

const NOW = Date.parse('2026-11-28T06:00:00Z');

describe('activation codes', () => {
  it('generates parseable codes with no ambiguous characters', () => {
    for (let i = 0; i < 200; i++) {
      const code = generateCode('premium', 12);
      assert.match(code, /^TULA-P12-[A-Z2-9]{4}-[A-Z2-9]{4}$/);
      assert.ok(![...code.slice(9).replace('-', '')].some((c) => !CODE_ALPHABET.includes(c)));
      assert.deepEqual(parseCode(code), { code, plan: 'premium', months: 12 });
    }
  });

  it('accepts sloppy user input', () => {
    assert.equal(parseCode(' tula b12 7kq4 x9mp ')?.code, 'TULA-B12-7KQ4-X9MP');
    assert.equal(parseCode('TULAP017KQ4X9MP')?.code, 'TULA-P01-7KQ4-X9MP');
  });

  it('rejects invalid codes', () => {
    assert.equal(parseCode('TULA-P12-7KQ4-X9M'), null); // too short
    assert.equal(parseCode('TULA-P06-7KQ4-X9MP'), null); // 6 months not sold
    assert.equal(parseCode('TULA-F12-7KQ4-X9MP'), null); // no free codes
    assert.equal(parseCode('TULA-P12-7KQ0-X9MP'), null); // 0 not in alphabet
    assert.equal(parseCode('ABCD-P12-7KQ4-X9MP'), null);
    assert.throws(() => generateCode('basic', 6));
  });

  it('hashes with a pepper', () => {
    const a = hashCode('TULA-P12-7KQ4-X9MP', 'pepper-1');
    assert.equal(a.length, 64);
    assert.notEqual(a, hashCode('TULA-P12-7KQ4-X9MP', 'pepper-2'));
    assert.throws(() => hashCode('TULA-P12-7KQ4-X9MP', ''));
  });

  it('knows list prices (incl. GST)', () => {
    assert.equal(listPricePaise('basic', 12), 4_999_00);
    assert.equal(listPricePaise('premium', 12), 9_999_00);
    assert.equal(listPricePaise('basic', 1), 499_00);
    assert.equal(listPricePaise('premium', 1), 999_00);
  });
});

describe('GST from inclusive price', () => {
  it('splits ₹4,999 intra-state', () => {
    const g = gstFromInclusive(4_999_00, '29');
    assert.equal(g.taxablePaise, 4_236_44);
    assert.equal(g.gstPaise, 762_56);
    assert.equal(g.cgstPaise + g.sgstPaise, g.gstPaise);
    assert.equal(g.cgstPaise, 381_28);
    assert.equal(g.igstPaise, 0);
  });

  it('puts the odd paisa in SGST (₹999)', () => {
    const g = gstFromInclusive(999_00, '29');
    assert.equal(g.taxablePaise, 846_61);
    assert.equal(g.gstPaise, 152_39);
    assert.equal(g.cgstPaise, 76_19);
    assert.equal(g.sgstPaise, 76_20);
  });

  it('uses IGST for another state (Tamil Nadu = 33)', () => {
    const g = gstFromInclusive(9_999_00, '33');
    assert.equal(g.taxablePaise, 8_473_73);
    assert.equal(g.igstPaise, 1_525_27);
    assert.equal(g.cgstPaise, 0);
  });

  it('reads the state from a GSTIN', () => {
    assert.equal(stateCodeFromGstin('29ABFCA1297C1ZQ'), '29');
    assert.equal(stateCodeFromGstin('bad'), null);
  });
});

describe('subscriptions', () => {
  it('adds calendar months safely', () => {
    assert.equal(new Date(addMonths(Date.parse('2027-01-31T00:00:00Z'), 1)).toISOString().slice(0, 10), '2027-02-28');
    assert.equal(new Date(addMonths(Date.parse('2026-11-28T00:00:00Z'), 12)).toISOString().slice(0, 10), '2027-11-28');
  });

  it('starts a new plan now', () => {
    const s = applyCode({ plan: 'free' }, 'basic', 12, NOW);
    assert.equal(s.plan, 'basic');
    assert.equal(s.validUntil, addMonths(NOW, 12));
  });

  it('early renewal extends from the current expiry', () => {
    const until = NOW + 10 * DAY_MS;
    const s = applyCode({ plan: 'premium', validUntil: until }, 'premium', 12, NOW);
    assert.equal(s.validUntil, addMonths(until, 12));
  });

  it('starts after the free trial ends', () => {
    const trialEnd = NOW + 20 * DAY_MS;
    const s = applyCode({ plan: 'free', trialEndsAt: trialEnd }, 'premium', 12, NOW);
    assert.equal(s.validUntil, addMonths(trialEnd, 12));
  });

  it('converts unused Basic time into Premium time by value', () => {
    const s = applyCode({ plan: 'basic', validUntil: NOW + 100 * DAY_MS }, 'premium', 12, NOW);
    const bonus = (s.validUntil as number) - addMonths(NOW, 12);
    // 100 Basic days × 4999/9999 ≈ 49.99 Premium days
    assert.ok(Math.abs(bonus / DAY_MS - 49.995) < 0.01, `bonus was ${bonus / DAY_MS} days`);
  });

  it('refuses a Basic code while Premium is active', () => {
    assert.throws(() => applyCode({ plan: 'premium', validUntil: NOW + DAY_MS }, 'basic', 12, NOW), SubscriptionError);
  });

  it('treats an expired Premium like free (new period starts now)', () => {
    const s = applyCode({ plan: 'premium', validUntil: NOW - 40 * DAY_MS }, 'basic', 12, NOW);
    assert.equal(s.validUntil, addMonths(NOW, 12));
  });
});

describe('effective plan and limits', () => {
  it('trial gives Premium', () => {
    assert.deepEqual(effectivePlan({ plan: 'free', trialEndsAt: NOW + DAY_MS }, NOW), { plan: 'premium', mode: 'full' });
  });
  it('grace period, then read-only', () => {
    const sub = { plan: 'basic' as const, validUntil: NOW - 3 * DAY_MS };
    assert.equal(effectivePlan(sub, NOW).mode, 'grace');
    assert.deepEqual(effectivePlan({ ...sub, validUntil: NOW - 8 * DAY_MS }, NOW), { plan: 'free', mode: 'readOnly' });
  });
  it('applies add-ons', () => {
    const l = limitsFor({ plan: 'premium', validUntil: NOW + DAY_MS, addOns: { extraFarmerPacks: 2, extraStaff: 1 } }, NOW);
    assert.equal(l.activeFarmers, 400);
    assert.equal(l.staff, 6);
    assert.equal(limitsFor({ plan: 'free' }, NOW).activeFarmers, 2);
    assert.equal(limitsFor({ plan: 'basic', validUntil: NOW + DAY_MS, addOns: { extraFarmerPacks: 3 } }, NOW).activeFarmers, 25);
  });
});

describe('invoices', () => {
  it('uses the Indian financial year', () => {
    assert.equal(financialYear(Date.parse('2026-11-28T00:00:00Z')), '2026-27');
    assert.equal(financialYear(Date.parse('2027-03-31T12:00:00Z')), '2026-27');
    assert.equal(financialYear(Date.parse('2027-03-31T19:00:00Z')), '2027-28'); // 1 Apr 00:30 IST
    assert.equal(invoiceNumber('2026-27', 42), 'TUL/2026-27/000042');
  });
});
