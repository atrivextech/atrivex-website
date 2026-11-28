import { strict as assert } from 'node:assert';
import { describe, it } from 'node:test';
import { addDays, daysBetween, istDayKey } from '../common/time';
import { normalizeIndianMobile } from '../farmers/addFarmer';
import { computeInterest, type InterestRule, type LedgerEntryLite } from '../ledger/interest';
import { haversineKm, marketId, nearestMarkets } from '../prices/geo';
import { ddmmyyyyToDayKey, mapRecord, rupeesToPaise } from '../prices/sources/dataGovIn';
import { groupByMarket } from '../prices/fetchDailyPrices';
import { t } from '../reminders/messages';

const RULE: InterestRule = { mode: 'simple', rateBpsPerMonth: 150 }; // ₹1.50 per ₹100 per month

let n = 0;
const e = (dayKey: string, type: LedgerEntryLite['type'], rupees: number, extra: Partial<LedgerEntryLite> = {}): LedgerEntryLite => ({
  id: `e${++n}`,
  dayKey,
  type,
  direction: type === 'REPAYMENT' || type === 'CROP_SETTLEMENT' ? 'credit' : 'debit',
  amountPaise: rupees * 100,
  ...extra,
});

describe('interest (simple, ₹ per ₹100 per month)', () => {
  it('₹10,000 for 30 days at 1.5 → ₹150', () => {
    const r = computeInterest([e('2026-01-01', 'ADVANCE', 10_000)], RULE, '2026-01-31');
    assert.equal(r.accruedInterestPaise, 150_00);
    assert.equal(r.principalPaise, 10_000_00);
    assert.equal(r.payoffPaise, 10_150_00);
  });

  it('no interest when mode is none', () => {
    const r = computeInterest([e('2026-01-01', 'ADVANCE', 10_000)], { mode: 'none', rateBpsPerMonth: 150 }, '2026-06-01');
    assert.equal(r.accruedInterestPaise, 0);
  });

  it('repayment pays interest first, then the oldest advance', () => {
    const r = computeInterest(
      [e('2026-01-01', 'ADVANCE', 10_000), e('2026-01-31', 'REPAYMENT', 5_150)],
      RULE,
      '2026-01-31',
    );
    assert.equal(r.accruedInterestPaise, 0);
    assert.equal(r.principalPaise, 5_000_00);
  });

  it('crop settlement larger than the debt leaves a credit', () => {
    const r = computeInterest([e('2026-01-01', 'ADVANCE', 1_000), e('2026-01-01', 'CROP_SETTLEMENT', 3_000)], RULE, '2026-02-01');
    assert.equal(r.principalPaise, 0);
    assert.equal(r.creditPaise, 2_000_00);
    assert.equal(r.payoffPaise, -2_000_00);
  });

  it('grace days are interest-free', () => {
    const r = computeInterest([e('2026-01-01', 'ADVANCE', 10_000)], { ...RULE, graceDays: 30 }, '2026-01-31');
    assert.equal(r.accruedInterestPaise, 0);
    const r2 = computeInterest([e('2026-01-01', 'ADVANCE', 10_000)], { ...RULE, graceDays: 30 }, '2026-03-02');
    assert.equal(r2.accruedInterestPaise, 150_00); // days 30–59
  });

  it('penalty rate after the due period', () => {
    const rule: InterestRule = { ...RULE, penaltyAfterDays: 30, penaltyRateBpsPerMonth: 300 };
    const r = computeInterest([e('2026-01-01', 'ADVANCE', 10_000)], rule, '2026-03-02');
    assert.equal(r.accruedInterestPaise, 150_00 + 300_00);
  });

  it('posting interest does not compound it', () => {
    const r = computeInterest(
      [e('2026-01-01', 'ADVANCE', 10_000), e('2026-01-31', 'INTEREST', 150)],
      RULE,
      '2026-03-02',
    );
    assert.equal(r.postedInterestPaise, 150_00);
    assert.equal(r.accruedInterestPaise, 150_00); // only on the ₹10,000 principal
    assert.equal(r.payoffPaise, 10_300_00);
  });

  it('a reversed advance disappears together with its reversal', () => {
    const adv = e('2026-01-01', 'ADVANCE', 10_000);
    const rev: LedgerEntryLite = { ...e('2026-01-02', 'REVERSAL', 10_000), direction: 'credit', refEntryId: adv.id };
    const r = computeInterest([adv, rev], RULE, '2026-02-01');
    assert.equal(r.payoffPaise, 0);
  });

  it('never rounds interest up against the farmer', () => {
    const r = computeInterest([e('2026-01-01', 'ADVANCE', 333)], RULE, '2026-01-02');
    // 33,300 paise × 150 / 300,000 = 16.65 paise → 16
    assert.equal(r.accruedInterestPaise, 16);
  });
});

describe('time helpers (IST)', () => {
  it('uses the IST calendar day', () => {
    assert.equal(istDayKey(Date.parse('2026-11-28T18:29:00Z')), '2026-11-28');
    assert.equal(istDayKey(Date.parse('2026-11-28T18:31:00Z')), '2026-11-29');
    assert.equal(addDays('2026-12-31', 1), '2027-01-01');
    assert.equal(daysBetween('2026-01-01', '2026-03-01'), 59);
  });
});

describe('farmers', () => {
  it('normalises Indian mobile numbers', () => {
    assert.equal(normalizeIndianMobile('98450 12345'), '+919845012345');
    assert.equal(normalizeIndianMobile('+91-98450-12345'), '+919845012345');
    assert.equal(normalizeIndianMobile('09845012345'), '+919845012345');
    assert.equal(normalizeIndianMobile('12345'), null);
    assert.equal(normalizeIndianMobile('5845012345'), null);
  });
});

describe('market prices', () => {
  const shivamogga = { lat: 13.9299, lng: 75.5681 };
  const markets = [
    { id: 'sagar', name: 'Sagar', district: 'Shivamogga', state: 'Karnataka', lat: 14.1667, lng: 75.0333 },
    { id: 'shimoga', name: 'Shimoga', district: 'Shivamogga', state: 'Karnataka', lat: 13.9299, lng: 75.5681 },
    { id: 'sirsi', name: 'Sirsi', district: 'Uttara Kannada', state: 'Karnataka', lat: 14.6195, lng: 74.8354 },
    { id: 'puttur', name: 'Puttur', district: 'Dakshina Kannada', state: 'Karnataka', lat: 12.7593, lng: 75.2016 },
  ];

  it('measures distance', () => {
    const km = haversineKm(shivamogga, markets[0]);
    assert.ok(km > 55 && km < 70, `Shivamogga–Sagar was ${km} km`);
  });

  it('finds nearest markets within a radius', () => {
    const near = nearestMarkets(shivamogga, markets, 80);
    assert.deepEqual(near.map((m) => m.id), ['shimoga', 'sagar']);
    assert.equal(nearestMarkets(shivamogga, markets, 200).length, 4);
  });

  it('builds stable market ids', () => {
    assert.equal(marketId('Karnataka', 'Uttara Kannada', 'Sirsi (APMC)'), 'karnataka__uttara-kannada__sirsi-apmc');
  });

  it('maps data.gov.in records', () => {
    assert.equal(ddmmyyyyToDayKey('28/11/2026'), '2026-11-28');
    assert.equal(rupeesToPaise('55,969'), 55_969_00);
    assert.equal(rupeesToPaise('0'), null);
    const row = mapRecord({
      state: 'Karnataka', district: 'Shimoga', market: 'Sagar', commodity: 'Arecanut(Betelnut/Supari)',
      variety: 'Rashi', grade: 'FAQ', arrival_date: '28/11/2026', min_price: '42009', max_price: '60610', modal_price: '58000',
    });
    assert.equal(row?.modalPaise, 58_000_00);
    assert.equal(row?.dayKey, '2026-11-28');
    const grouped = groupByMarket([row!, { ...row!, variety: 'Chali' }], 'agmarknet');
    assert.equal(grouped.size, 1);
    assert.equal([...grouped.values()][0].items.length, 2);
  });
});

describe('notification text', () => {
  it('is available in all 5 languages, falling back to English', () => {
    assert.equal(t('planEndsInDays', 'en', { n: 7 }), 'Your plan ends in 7 days');
    assert.match(t('planEndsInDays', 'kn', { n: 7 }), /7/);
    assert.equal(t('hearingTomorrow', 'xx'), 'Court hearing tomorrow');
    for (const loc of ['kn', 'hi', 'ta', 'te']) assert.notEqual(t('chequeToday', loc), t('chequeToday', 'en'));
  });
});
