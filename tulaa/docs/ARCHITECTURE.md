# Architecture

## Stack

| Layer | Choice | Why |
|---|---|---|
| App | Flutter (Android first, then iOS) | One codebase. Good offline support. Renders Kannada, Hindi, Tamil and Telugu scripts. |
| Auth | Firebase Auth: phone OTP (farmers/staff), Google (owners) | Free tier. Phone OTP is billed per SMS, so use it only where it's needed. |
| Database | Cloud Firestore, `asia-south1` (Mumbai) | Offline cache and real-time sync. Data stays in India. |
| Server logic | Cloud Functions v2 (TypeScript, Node 22) | All money calculations, plan limits and codes run here, never on the phone. |
| Files | Cloud Storage (ID cards, case documents, bills) | Images compressed to ~100 KB on the phone before upload. |
| Push | Firebase Cloud Messaging | Free. |
| Abuse protection | App Check (Play Integrity / App Attest) | Stops scripts calling the backend directly. |
| Crash / analytics | Crashlytics, Analytics | Free. |
| Admin panel | Web app (Flutter web or Next.js on the Atrivex site) | Uses the same Functions with the `admin` custom claim. |

The project must be on the **Blaze** (pay-as-you-go) plan, because Functions and Storage need it.
Free monthly quotas still apply. **Set a budget alert**, because Blaze has no hard spending cap.

## Money rules (non-negotiable)

1. **Amounts are whole paise (integers).** Never use floating point for money.
2. **The ledger is append-only.** Entries are never edited or deleted. A mistake is corrected with a `REVERSAL` entry that points to the original.
3. **Only Cloud Functions change balances.** The phone calls `postLedgerEntry`, the function validates
   and writes the entry, and it updates `farmer.balancePaise` in the same transaction. Security rules block client writes to the ledger and balances.
4. **Offline entries are pending.** Entries made offline are queued as drafts and shown with a "pending" badge until the server accepts them. An unconfirmed balance is never shown as final.
5. **Days are locked when closed.** After a `dayClose/{yyyy-mm-dd}` document exists, entries for that day are refused. Corrections then go on the current day as reversals.

## Firestore data model

```
users/{uid}
  name, phone, locale ('kn'|'hi'|'en'|'ta'|'te'), fcmTokens[], createdAt

mandis/{mandiId}
  name, ownerUid, gstin?, address, village, district, state, stateCode, geo{lat,lng}
  crops: [cropId]                       # templates from cropTemplates/
  subscription: { plan: 'free'|'basic'|'premium', validUntil, trialEndsAt,
                  addOns: { extraFarmerPacks, extraStaff } }
  counts: { activeFarmers, staff, courtCases }      # maintained by Functions
  settings: { interest: { mode: 'none'|'simple', rateBpsPerMonth, graceDays, penaltyAfterDays, penaltyRateBpsPerMonth },
              # rateBpsPerMonth 150 = "₹1.50 per ₹100 per month"; per-farmer override for interest-free deals
              deductions: [{ code, label, type: 'perBag'|'perQuintal'|'percent'|'flat', value }],
              billLanguage: 'farmer'|'kn'|..., dayCloseEnabled }

mandis/{mandiId}/members/{uid}
  role: 'owner'|'manager'|'staff'
  permissions: { viewIds, viewCases, editInterest, closeDay, exportData }

mandis/{mandiId}/farmers/{farmerId}
  name, phone, village, locale, photoPath?
  ids: [{ type: 'aadhaar_masked'|'voter'|'ration'|'pan', last4, storagePath }]
  consent: { at, method: 'otp'|'signature', version }
  guarantor?: { name, phone, relation }
  balancePaise                          # Functions only
  status: 'active'|'archived'
  linkedUid?                            # farmer's own app account

mandis/{mandiId}/farmerAccess/{farmerUid}    # lets a farmer read their own data
  farmerId

mandis/{mandiId}/ledger/{entryId}       # append-only, Functions only
  farmerId, type: 'ADVANCE'|'REPAYMENT'|'CROP_SETTLEMENT'|'INTEREST'|'ADJUSTMENT'|'REVERSAL'
  direction: 'debit'|'credit', amountPaise, mode: 'cash'|'bank'|'upi'|'crop'
  dayKey 'yyyy-mm-dd', note, refEntryId?, deliveryId?
  ack: { status: 'pending'|'confirmed'|'disputed', method, at }
  balanceAfterPaise, createdBy, createdAt

mandis/{mandiId}/deliveries/{id}
  farmerId, cropId, dayKey
  lines: [{ grade, bags, grossKg, tareKg, moisturePct, sampleKg, netKg, ratePerQuintalPaise, amountPaise }]
  deductions: [{ code, amountPaise }], netAmountPaise, settlementEntryId

mandis/{mandiId}/cheques/{id}           farmerId, kind: 'cheque'|'promissory', number, bank, amountPaise, date, status
mandis/{mandiId}/courtCases/{id}        farmerId, caseType: 'NI138'|'civil'|'other', court, cnr, advocate,
                                         feesPaise, nextHearingDate, hearings[], documents[], status
mandis/{mandiId}/stock/{cropId_grade}   bags, kg                         (Premium)
mandis/{mandiId}/buyers/{id}            name, phone, gstin, balancePaise (Premium)
mandis/{mandiId}/sales/{id}             buyerId, lines[], amountPaise    (Premium)
mandis/{mandiId}/expenses/{id}          category, amountPaise, mode, dayKey
mandis/{mandiId}/dayClose/{dayKey}      closedBy, closedAt, cashInHandPaise
mandis/{mandiId}/rateBroadcasts/{id}    cropId, grade, ratePerQuintalPaise, dayKey (Premium)
mandis/{mandiId}/audit/{id}             who, what, before, after, at (Premium)

cropTemplates/{cropId}                  copied from data/crops/*.json
markets/{marketId}                      name, district, state, lat, lng, sourceIds{agmarknet, state}
prices/{dayKey}/markets/{marketId}      items: [{ cropId, variety, grade, minPaise, maxPaise, modalPaise, arrivalsQtl }],
                                         source, fetchedAt
activationCodes/{sha256}                plan, months, status: 'issued'|'redeemed'|'revoked', redeemBy,
                                         issuedTo{name,phone}, payment{utr, amountPaise}, resellerId,
                                         issuedAt, issuedBy, redeemedAt, redeemedBy, mandiId
invoices/{id}                           number, mandiId, gstin?, placeOfSupply, plan, months,
                                         totalPaise, taxablePaise, cgstPaise, sgstPaise, igstPaise, issuedAt
rateLimits/{uid}                        codeAttempts[], …
```

## Security model (see `firestore.rules`, `storage.rules`)

- A user can read a mandi only if they have a `members/{uid}` document in it.
- `ledger`, `farmers.balancePaise`, `counts`, `subscription`, `activationCodes`, `invoices` and `prices`:
  **clients can never write these**. Only Cloud Functions (Admin SDK) can.
- Adding farmers goes through `addFarmer` (callable) so plan limits are enforced on the server.
- ID-card images and case documents can be read only by members whose `permissions.viewIds` /
  `permissions.viewCases` is true (Storage rules check Firestore).
- Farmers read their own `farmers/{id}` and `ledger` entries through `farmerAccess/{uid}`.
- Aadhaar: store **only the last 4 digits** plus a masked image. Never store the full number.

## Market prices and GPS

```
  data.gov.in (Agmarknet)  ─┐
  State APMC portal         ├─▶  fetchDailyPrices (scheduled, 18:30 IST)  ─▶  prices/{day}/markets/{id}
  "From mandi" broadcasts  ─┘                                              │
                                                                            ▼
            phone GPS ─▶ nearest markets (calculated on the phone, no Maps API) ─▶ read only those docs
```

- **Market master** (`data/markets/`): the APMC markets with latitude/longitude, geocoded once by us,
  stored in `markets/` and bundled in the app.
- **Distance:** the phone calculates haversine distance itself, so no paid Google Maps / Geocoding API is needed.
  `functions/src/prices/geo.ts` does the same calculation on the server side.
- **Privacy:** only the district is stored, never exact coordinates. If location permission is refused, the user picks a district.
- **Cost:** one small document per market per day. The phone reads only nearby markets and caches them offline.
- **Data access:** data.gov.in's daily-price resource has listed "no API available" (request access through the portal).
  Confirm the access method and terms, and those of the state portal, before going live. The adapters in
  `functions/src/prices/sources/` keep this swappable.

## Offline

- Firestore offline persistence is on, so lists, balances and rates are readable without network.
- New entries go to a local outbox and are sent to `postLedgerEntry` when the phone is back online.
  The UI shows them as **pending** until the server confirms.

## Localization

- Flutter `gen-l10n` with ARB files: `app_en.arb` (template), `app_kn.arb`, `app_hi.arb`, `app_ta.arb`, `app_te.arb`.
- Numbers use Indian grouping (₹1,23,456.00).
- Bills use the farmer's language, including the amount in words.
- **Every translation must be checked by a native speaker before release.**
