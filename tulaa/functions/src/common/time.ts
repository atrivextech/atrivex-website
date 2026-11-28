/** India Standard Time is UTC+05:30 with no daylight saving. */
const IST_OFFSET_MS = (5 * 60 + 30) * 60 * 1000;

/** Business day key in IST, e.g. "2026-11-28". Ledger entries and day-close use this. */
export function istDayKey(ms: number): string {
  return new Date(ms + IST_OFFSET_MS).toISOString().slice(0, 10);
}

/** Add whole days to a day key. */
export function addDays(dayKey: string, days: number): string {
  const d = new Date(`${dayKey}T00:00:00Z`);
  d.setUTCDate(d.getUTCDate() + days);
  return d.toISOString().slice(0, 10);
}

/** Whole days from `fromDayKey` to `toDayKey` (negative if `to` is earlier). */
export function daysBetween(fromDayKey: string, toDayKey: string): number {
  const a = Date.parse(`${fromDayKey}T00:00:00Z`);
  const b = Date.parse(`${toDayKey}T00:00:00Z`);
  return Math.round((b - a) / 86_400_000);
}

export function isDayKey(v: unknown): v is string {
  return typeof v === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(v) && !Number.isNaN(Date.parse(`${v}T00:00:00Z`));
}
