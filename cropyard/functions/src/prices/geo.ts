export interface LatLng {
  lat: number;
  lng: number;
}

export interface MarketPoint extends LatLng {
  id: string;
  name: string;
  district: string;
  state: string;
}

const EARTH_RADIUS_KM = 6371;
const toRad = (deg: number) => (deg * Math.PI) / 180;

/** Great-circle distance in km. The phone does the same, so no paid Maps API is needed. */
export function haversineKm(a: LatLng, b: LatLng): number {
  const dLat = toRad(b.lat - a.lat);
  const dLng = toRad(b.lng - a.lng);
  const h = Math.sin(dLat / 2) ** 2 + Math.cos(toRad(a.lat)) * Math.cos(toRad(b.lat)) * Math.sin(dLng / 2) ** 2;
  return 2 * EARTH_RADIUS_KM * Math.asin(Math.min(1, Math.sqrt(h)));
}

/** Markets within `radiusKm`, nearest first (at most `limit`). */
export function nearestMarkets<T extends MarketPoint>(
  from: LatLng,
  markets: T[],
  radiusKm = 50,
  limit = 20,
): Array<T & { distanceKm: number }> {
  return markets
    .map((m) => ({ ...m, distanceKm: Math.round(haversineKm(from, m) * 10) / 10 }))
    .filter((m) => m.distanceKm <= radiusKm)
    .sort((a, b) => a.distanceKm - b.distanceKm)
    .slice(0, limit);
}

/** Stable document id for a market, e.g. "karnataka__shivamogga__sagar". */
export function marketId(state: string, district: string, market: string): string {
  const slug = (s: string) =>
    s
      .toLowerCase()
      .normalize('NFKD')
      .replace(/[^a-z0-9]+/g, '-')
      .replace(/^-|-$/g, '');
  return `${slug(state)}__${slug(district)}__${slug(market)}`;
}
