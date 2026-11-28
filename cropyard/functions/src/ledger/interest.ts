import { daysBetween, addDays } from '../common/time';

/**
 * Interest as mandis actually quote it: "₹ X per ₹100 per month", simple interest (no compounding),
 * 30-day month. Stored as basis points per month to stay in integers: 1.5 per 100 per month → 150.
 */
export interface InterestRule {
  mode: 'none' | 'simple';
  /** 150 = ₹1.50 per ₹100 per month (= 18% a year). */
  rateBpsPerMonth: number;
  /** Interest-free days counted from each advance's date. */
  graceDays?: number;
  /** After this many days from the advance, the penalty rate applies to what remains of it. */
  penaltyAfterDays?: number;
  penaltyRateBpsPerMonth?: number;
}

export type EntryType = 'ADVANCE' | 'REPAYMENT' | 'CROP_SETTLEMENT' | 'INTEREST' | 'ADJUSTMENT' | 'REVERSAL';

export interface LedgerEntryLite {
  id: string;
  dayKey: string;
  type: EntryType;
  direction: 'debit' | 'credit';
  amountPaise: number;
  /** For REVERSAL: the entry it cancels. */
  refEntryId?: string | null;
}

export interface InterestResult {
  /** Advances not yet repaid. */
  principalPaise: number;
  /** Interest already posted to the ledger (INTEREST entries) and not yet paid. */
  postedInterestPaise: number;
  /** Interest accrued up to `asOf` but not yet posted to the ledger. */
  accruedInterestPaise: number;
  /** Non-interest-bearing debits (ADJUSTMENT debits such as fees). */
  chargesPaise: number;
  /** Money paid in excess (the mandi owes the farmer). */
  creditPaise: number;
  /** What the farmer owes if they settle today: principal + interest + charges − credit. */
  payoffPaise: number;
}

interface Lot {
  startDay: string; // advance date
  remaining: bigint;
}

const DENOMINATOR = 10_000n * 30n; // bps → fraction, per 30-day month

/** Removes REVERSAL entries and the entries they cancel. */
export function withoutReversed(entries: LedgerEntryLite[]): LedgerEntryLite[] {
  const reversed = new Set(entries.filter((e) => e.type === 'REVERSAL' && e.refEntryId).map((e) => e.refEntryId));
  return entries.filter((e) => e.type !== 'REVERSAL' && !reversed.has(e.id));
}

/**
 * Replays a farmer's ledger day by day and works out principal, interest and payoff as of `asOf`.
 * Credits pay off, in order: posted interest → accrued interest → charges → oldest advance first.
 */
export function computeInterest(entries: LedgerEntryLite[], rule: InterestRule, asOf: string): InterestResult {
  const list = withoutReversed(entries)
    .filter((e) => e.dayKey <= asOf)
    .sort((a, b) => (a.dayKey < b.dayKey ? -1 : a.dayKey > b.dayKey ? 1 : 0));

  const lots: Lot[] = [];
  let posted = 0n;
  let accruedNumerator = 0n; // in paise × DENOMINATOR
  let charges = 0n;
  let credit = 0n;

  const accrueDay = (day: string) => {
    if (rule.mode !== 'simple') return;
    for (const lot of lots) {
      if (lot.remaining <= 0n) continue;
      const age = daysBetween(lot.startDay, day);
      if (age < (rule.graceDays ?? 0)) continue;
      const usePenalty = rule.penaltyAfterDays !== undefined && age >= rule.penaltyAfterDays;
      const bps = BigInt(usePenalty ? rule.penaltyRateBpsPerMonth ?? rule.rateBpsPerMonth : rule.rateBpsPerMonth);
      accruedNumerator += lot.remaining * bps;
    }
  };

  const applyCredit = (amount: bigint) => {
    let left = amount;
    const take = (available: bigint) => {
      const t = left < available ? left : available;
      left -= t;
      return t;
    };
    posted -= take(posted);
    const accruedWhole = accruedNumerator / DENOMINATOR;
    accruedNumerator -= take(accruedWhole) * DENOMINATOR;
    charges -= take(charges);
    for (const lot of lots) {
      if (left === 0n) break;
      lot.remaining -= take(lot.remaining);
    }
    credit += left;
  };

  const applyDebitToCredit = (amount: bigint): bigint => {
    const used = amount < credit ? amount : credit;
    credit -= used;
    return amount - used;
  };

  let cursor = list.length ? list[0].dayKey : asOf;
  let i = 0;
  while (cursor <= asOf) {
    // Entries on `cursor` take effect for the whole day; interest for the day is accrued after them.
    for (; i < list.length && list[i].dayKey === cursor; i++) {
      const e = list[i];
      const amt = BigInt(e.amountPaise);
      if (e.direction === 'credit') {
        applyCredit(amt);
      } else if (e.type === 'ADVANCE') {
        const net = applyDebitToCredit(amt);
        if (net > 0n) lots.push({ startDay: e.dayKey, remaining: net });
      } else if (e.type === 'INTEREST') {
        // Posting interest moves it from "accrued" to "posted"; it never earns interest itself.
        const net = applyDebitToCredit(amt);
        const fromAccrued = net * DENOMINATOR <= accruedNumerator ? net : accruedNumerator / DENOMINATOR;
        accruedNumerator -= fromAccrued * DENOMINATOR;
        posted += net;
      } else {
        charges += applyDebitToCredit(amt);
      }
    }
    if (cursor === asOf) break;
    accrueDay(cursor);
    cursor = addDays(cursor, 1);
  }

  const principal = lots.reduce((s, l) => s + l.remaining, 0n);
  const accrued = accruedNumerator / DENOMINATOR; // round down: never over-charge a farmer
  const payoff = principal + posted + accrued + charges - credit;
  return {
    principalPaise: Number(principal),
    postedInterestPaise: Number(posted),
    accruedInterestPaise: Number(accrued),
    chargesPaise: Number(charges),
    creditPaise: Number(credit),
    payoffPaise: Number(payoff),
  };
}
