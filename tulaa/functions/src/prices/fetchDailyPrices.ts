import { getFirestore } from 'firebase-admin/firestore';
import * as logger from 'firebase-functions/logger';
import { onSchedule } from 'firebase-functions/v2/scheduler';
import { DATA_GOV_API_KEY } from '../common/options';
import { istDayKey } from '../common/time';
import { marketId } from './geo';
import { DataGovInSource } from './sources/dataGovIn';
import type { PriceRow } from './sources/types';

/** States fetched every day. Add states as the app expands (names as Agmarknet spells them). */
export const PRICE_STATES = ['Karnataka', 'Kerala', 'Tamil Nadu', 'Andhra Pradesh', 'Telangana'];

export interface MarketDayDoc {
  state: string;
  district: string;
  market: string;
  source: string;
  items: Array<{ commodity: string; variety: string; grade: string; minPaise: number; maxPaise: number; modalPaise: number }>;
}

/** Groups rows into one document per market, so the phone reads 1 small doc per nearby market. */
export function groupByMarket(rows: PriceRow[], source: string): Map<string, MarketDayDoc> {
  const out = new Map<string, MarketDayDoc>();
  for (const r of rows) {
    const id = marketId(r.state, r.district, r.market);
    let doc = out.get(id);
    if (!doc) {
      doc = { state: r.state, district: r.district, market: r.market, source, items: [] };
      out.set(id, doc);
    }
    doc.items.push({
      commodity: r.commodity,
      variety: r.variety,
      grade: r.grade,
      minPaise: r.minPaise,
      maxPaise: r.maxPaise,
      modalPaise: r.modalPaise,
    });
  }
  return out;
}

/** Every evening at 18:30 IST: pull today's prices and store prices/{day}/markets/{marketId}. */
export const fetchDailyPrices = onSchedule(
  { schedule: '30 18 * * *', timeZone: 'Asia/Kolkata', secrets: [DATA_GOV_API_KEY], timeoutSeconds: 540, memory: '512MiB' },
  async () => {
    const dayKey = istDayKey(Date.now());
    const source = new DataGovInSource(DATA_GOV_API_KEY.value());
    const rows = await source.fetchDay(dayKey, PRICE_STATES);
    const grouped = groupByMarket(rows, source.id);

    const db = getFirestore();
    const writer = db.bulkWriter();
    const now = Date.now();
    for (const [id, doc] of grouped) {
      writer.set(db.doc(`prices/${dayKey}/markets/${id}`), { ...doc, fetchedAt: now });
      // Keep the market master current (name/district/state); lat/lng is filled once by data/markets tooling.
      writer.set(db.doc(`markets/${id}`), { name: doc.market, district: doc.district, state: doc.state, lastPriceDay: dayKey }, { merge: true });
    }
    await writer.close();
    await db.doc(`prices/${dayKey}`).set({ markets: grouped.size, rows: rows.length, fetchedAt: now, sources: [source.id] }, { merge: true });
    logger.info('prices stored', { dayKey, markets: grouped.size, rows: rows.length });
  },
);
