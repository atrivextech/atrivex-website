/**
 * Settlement maths for a delivery (patti). Weights are carried in grams and money in paise,
 * both as integers, so nothing is lost to floating point.
 */

export interface DeliveryLineInput {
  grade: string;
  bags: number;
  grossKg: number;
  /** Bag weight deducted per bag. */
  tareKgPerBag?: number;
  /** Sample cut taken for quality check. */
  sampleKg?: number;
  moisturePct?: number | null;
  ratePerQuintalPaise: number;
}

export interface DeductionRule {
  code: string;
  label?: string;
  type: 'perBag' | 'perQuintal' | 'percent' | 'flat';
  /** For perBag / perQuintal / flat. */
  valuePaise?: number;
  /** For percent: basis points of the gross amount (100 bps = 1%). */
  valueBps?: number;
}

export interface SettledLine extends DeliveryLineInput {
  netGrams: number;
  amountPaise: number;
}

export interface Settlement {
  lines: SettledLine[];
  totalBags: number;
  totalNetGrams: number;
  grossAmountPaise: number;
  deductions: Array<{ code: string; label: string; amountPaise: number }>;
  totalDeductionsPaise: number;
  netAmountPaise: number;
}

export class SettlementError extends Error {}

const toGrams = (kg: number | undefined) => Math.round((kg ?? 0) * 1000);

export function computeSettlement(lines: DeliveryLineInput[], rules: DeductionRule[] = []): Settlement {
  if (!Array.isArray(lines) || lines.length === 0) throw new SettlementError('Add at least one grade line.');
  if (lines.length > 30) throw new SettlementError('Too many lines.');

  const settled: SettledLine[] = lines.map((l, i) => {
    if (!l.grade || typeof l.grade !== 'string') throw new SettlementError(`Line ${i + 1}: grade is required.`);
    if (!Number.isInteger(l.bags) || l.bags < 0 || l.bags > 10_000) throw new SettlementError(`Line ${i + 1}: bags must be a whole number.`);
    if (!(l.grossKg > 0) || l.grossKg > 1_000_000) throw new SettlementError(`Line ${i + 1}: enter the gross weight.`);
    if (!Number.isInteger(l.ratePerQuintalPaise) || l.ratePerQuintalPaise <= 0) throw new SettlementError(`Line ${i + 1}: enter the rate.`);
    const netGrams = toGrams(l.grossKg) - l.bags * toGrams(l.tareKgPerBag) - toGrams(l.sampleKg);
    if (netGrams <= 0) throw new SettlementError(`Line ${i + 1}: net weight is zero or less.`);
    // 1 quintal = 100 kg = 100,000 g
    const amountPaise = Math.round((netGrams * l.ratePerQuintalPaise) / 100_000);
    return { ...l, netGrams, amountPaise };
  });

  const totalBags = settled.reduce((s, l) => s + l.bags, 0);
  const totalNetGrams = settled.reduce((s, l) => s + l.netGrams, 0);
  const grossAmountPaise = settled.reduce((s, l) => s + l.amountPaise, 0);

  const deductions = rules
    .map((r) => {
      let amountPaise = 0;
      switch (r.type) {
        case 'perBag':
          amountPaise = totalBags * (r.valuePaise ?? 0);
          break;
        case 'perQuintal':
          amountPaise = Math.round((totalNetGrams * (r.valuePaise ?? 0)) / 100_000);
          break;
        case 'percent':
          amountPaise = Math.round((grossAmountPaise * (r.valueBps ?? 0)) / 10_000);
          break;
        case 'flat':
          amountPaise = r.valuePaise ?? 0;
          break;
      }
      return { code: r.code, label: r.label ?? r.code, amountPaise: Math.max(0, amountPaise) };
    })
    .filter((d) => d.amountPaise > 0);

  const totalDeductionsPaise = deductions.reduce((s, d) => s + d.amountPaise, 0);
  return {
    lines: settled,
    totalBags,
    totalNetGrams,
    grossAmountPaise,
    deductions,
    totalDeductionsPaise,
    netAmountPaise: grossAmountPaise - totalDeductionsPaise,
  };
}
