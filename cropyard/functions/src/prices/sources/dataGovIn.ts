import type { PriceRow, PriceSource } from './types';

/**
 * Agmarknet daily mandi prices published on data.gov.in
 * ("Current Daily Price of Various Commodities from Various Markets (Mandi)").
 *
 * ⚠️ Before going live: confirm the API access for this resource (the portal has listed
 * "no API available — request access") and its terms of reuse. Set RESOURCE_ID to the id the
 * portal gives you. The field names below are the ones that dataset publishes.
 */
const BASE = 'https://api.data.gov.in/resource';
export const DATA_GOV_RESOURCE_ID = process.env.DATA_GOV_RESOURCE_ID ?? '9ef84268-d588-465a-a308-a864a43d0070';
const PAGE = 1000;

interface ApiRecord {
  state: string;
  district: string;
  market: string;
  commodity: string;
  variety: string;
  grade: string;
  arrival_date: string; // dd/mm/yyyy
  min_price: string | number;
  max_price: string | number;
  modal_price: string | number;
}

/** "28/11/2026" → "2026-11-28" */
export function ddmmyyyyToDayKey(s: string): string | null {
  const m = /^(\d{2})\/(\d{2})\/(\d{4})$/.exec(s?.trim() ?? '');
  return m ? `${m[3]}-${m[2]}-${m[1]}` : null;
}

/** ₹/quintal (string or number) → paise, or null if not a sensible price. */
export function rupeesToPaise(v: string | number): number | null {
  const n = typeof v === 'number' ? v : Number(String(v).replace(/,/g, ''));
  return Number.isFinite(n) && n > 0 ? Math.round(n * 100) : null;
}

export function mapRecord(r: ApiRecord): PriceRow | null {
  const dayKey = ddmmyyyyToDayKey(r.arrival_date);
  const minPaise = rupeesToPaise(r.min_price);
  const maxPaise = rupeesToPaise(r.max_price);
  const modalPaise = rupeesToPaise(r.modal_price);
  if (!dayKey || minPaise === null || maxPaise === null || modalPaise === null) return null;
  return {
    state: r.state.trim(),
    district: r.district.trim(),
    market: r.market.trim(),
    commodity: r.commodity.trim(),
    variety: r.variety?.trim() ?? '',
    grade: r.grade?.trim() ?? '',
    dayKey,
    minPaise,
    maxPaise,
    modalPaise,
    arrivalsQtl: null,
  };
}

export class DataGovInSource implements PriceSource {
  readonly id = 'agmarknet';
  constructor(private readonly apiKey: string) {}

  async fetchDay(dayKey: string, states: string[]): Promise<PriceRow[]> {
    const [y, m, d] = dayKey.split('-');
    const rows: PriceRow[] = [];
    for (const state of states) {
      for (let offset = 0; ; offset += PAGE) {
        const url = new URL(`${BASE}/${DATA_GOV_RESOURCE_ID}`);
        url.searchParams.set('api-key', this.apiKey);
        url.searchParams.set('format', 'json');
        url.searchParams.set('limit', String(PAGE));
        url.searchParams.set('offset', String(offset));
        url.searchParams.set('filters[state]', state);
        url.searchParams.set('filters[arrival_date]', `${d}/${m}/${y}`);
        const res = await fetch(url, { signal: AbortSignal.timeout(30_000) });
        if (!res.ok) throw new Error(`data.gov.in ${res.status} for ${state}`);
        const body = (await res.json()) as { records?: ApiRecord[] };
        const records = body.records ?? [];
        for (const r of records) {
          const row = mapRecord(r);
          if (row) rows.push(row);
        }
        if (records.length < PAGE) break;
      }
    }
    return rows;
  }
}
