import { SELLER } from '../config/brand';

/** Indian financial year label for a date, e.g. 2026-11-28 → "2026-27" (FY runs April–March, IST). */
export function financialYear(ms: number): string {
  const ist = new Date(ms + (5 * 60 + 30) * 60 * 1000);
  const y = ist.getUTCFullYear();
  const start = ist.getUTCMonth() >= 3 ? y : y - 1;
  return `${start}-${String((start + 1) % 100).padStart(2, '0')}`;
}

/** e.g. "TUL/2026-27/000042" — sequential per financial year, as GST rules expect. */
export function invoiceNumber(fy: string, sequence: number): string {
  return `${SELLER.invoicePrefix}/${fy}/${String(sequence).padStart(6, '0')}`;
}
