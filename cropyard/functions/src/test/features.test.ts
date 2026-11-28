import { strict as assert } from 'node:assert';
import { describe, it } from 'node:test';
import { SettlementError, computeSettlement } from '../deliveries/settlement';
import { cashSummary } from '../mandis/dayClose';
import { saleTotals } from '../trading/trading';
import { interestRuleFrom } from '../ledger/statement';

describe('delivery settlement (patti)', () => {
  it('works out net weight, amount and deductions', () => {
    const bill = computeSettlement(
      [
        { grade: 'rashi', bags: 10, grossKg: 705, tareKgPerBag: 0.5, sampleKg: 0, ratePerQuintalPaise: 55_000_00 },
        { grade: 'chali', bags: 2, grossKg: 140.25, tareKgPerBag: 0.5, sampleKg: 0.25, ratePerQuintalPaise: 45_000_00 },
      ],
      [
        { code: 'hamali', type: 'perBag', valuePaise: 15_00 },
        { code: 'commission', type: 'percent', valueBps: 150 },
        { code: 'transport', type: 'flat', valuePaise: 500_00 },
        { code: 'zero', type: 'flat', valuePaise: 0 },
      ],
    );
    // Rashi: 705 − 5 = 700 kg × ₹55,000/qtl = ₹3,85,000
    assert.equal(bill.lines[0].netGrams, 700_000);
    assert.equal(bill.lines[0].amountPaise, 3_85_000_00);
    // Chali: 140.25 − 1 − 0.25 = 139 kg × ₹45,000/qtl = ₹62,550
    assert.equal(bill.lines[1].netGrams, 139_000);
    assert.equal(bill.lines[1].amountPaise, 62_550_00);
    assert.equal(bill.grossAmountPaise, 4_47_550_00);
    assert.equal(bill.totalBags, 12);
    assert.deepEqual(bill.deductions.map((d) => [d.code, d.amountPaise]), [
      ['hamali', 180_00],
      ['commission', 6_713_25],
      ['transport', 500_00],
    ]);
    assert.equal(bill.netAmountPaise, 4_47_550_00 - 180_00 - 6_713_25 - 500_00);
  });

  it('per-quintal deduction uses net weight', () => {
    const bill = computeSettlement([{ grade: 'a', bags: 0, grossKg: 250, ratePerQuintalPaise: 100_00 }], [{ code: 'fee', type: 'perQuintal', valuePaise: 10_00 }]);
    assert.equal(bill.deductions[0].amountPaise, 25_00);
  });

  it('rejects bad lines', () => {
    assert.throws(() => computeSettlement([]), SettlementError);
    assert.throws(() => computeSettlement([{ grade: 'a', bags: 1, grossKg: 0.4, tareKgPerBag: 0.5, ratePerQuintalPaise: 1 }]), SettlementError);
    assert.throws(() => computeSettlement([{ grade: '', bags: 1, grossKg: 10, ratePerQuintalPaise: 1 }]), SettlementError);
    assert.throws(() => computeSettlement([{ grade: 'a', bags: 1.5, grossKg: 10, ratePerQuintalPaise: 1 }]), SettlementError);
  });
});

describe('cash book', () => {
  it('opening + in − out = closing', () => {
    const s = cashSummary(10_000_00, [
      { kind: 'ledger', direction: 'in', amountPaise: 5_000_00 },
      { kind: 'ledger', direction: 'out', amountPaise: 12_000_00 },
      { kind: 'expense', direction: 'out', amountPaise: 300_00 },
      { kind: 'buyerPayment', direction: 'in', amountPaise: 1_000_00 },
    ]);
    assert.deepEqual(s, { openingPaise: 10_000_00, inPaise: 6_000_00, outPaise: 12_300_00, closingPaise: 3_700_00 });
  });
});

describe('sales', () => {
  it('totals a sale', () => {
    const t = saleTotals([{ grade: 'rashi', bags: 5, netKg: 350, ratePerQuintalPaise: 56_000_00 }]);
    assert.equal(t.amountPaise, 1_96_000_00);
    assert.equal(t.lines[0].netGrams, 350_000);
  });
  it('rejects incomplete lines', () => {
    assert.throws(() => saleTotals([{ grade: 'x', bags: 1, netKg: 0, ratePerQuintalPaise: 1 }]));
  });
});

describe('interest rule', () => {
  it('farmer override wins over mandi settings', () => {
    const r = interestRuleFrom({ interest: { mode: 'simple', rateBpsPerMonth: 150, graceDays: 30 } }, { mode: 'none' });
    assert.equal(r.mode, 'none');
    assert.equal(r.rateBpsPerMonth, 150);
    assert.equal(r.graceDays, 30);
  });
  it('defaults to no interest when nothing is set', () => {
    assert.deepEqual(interestRuleFrom(undefined, undefined), { mode: 'none', rateBpsPerMonth: 0, graceDays: 0, penaltyAfterDays: undefined, penaltyRateBpsPerMonth: undefined });
  });
});
