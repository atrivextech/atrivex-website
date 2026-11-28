# Market master (APMC markets with location)

GPS market rates need every market's latitude/longitude. Agmarknet gives market **names**
(state / district / market) but no coordinates, so we build the list once and keep it updated.

## Building it

1. **Market names:** after the first few `fetchDailyPrices` runs, `markets/{id}` fills with every
   market that reported prices (`name`, `district`, `state`). Export that list.
2. **Coordinates:** geocode each market once, e.g. by matching it to its town or village in
   OpenStreetMap / Census data (offline is fine), or by looking it up by hand for the first ~150 markets in
   Karnataka, Kerala, Tamil Nadu, Andhra Pradesh and Telangana. Use the APMC **yard** location if you
   know it, otherwise the town centre.
3. **Save** as `markets.json` in this folder (`[{ id, name, district, state, lat, lng }]`). A small
   admin script uploads it to `markets/` (merge), and the app bundles a copy for offline use.

Ids follow `functions/src/prices/geo.ts → marketId(state, district, market)`, for example
`karnataka__shimoga__sagar`.

## Rules

- No paid Google Maps / Geocoding API is needed at runtime. The phone calculates distances itself.
- Store coordinates for **markets** only. Never store the user's coordinates (only their district).
- `app/lib/features/market_rates/sample_markets.dart` holds 12 approximate arecanut markets for
  development only. Replace it with this master list.
