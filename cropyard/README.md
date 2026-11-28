# Tulaa

**Your market yard, in your pocket.**

A multilingual digital *khata* for agricultural traders (mandis) and the farmers they work with.
It covers the whole loop that today lives in paper books:

> **advance (mungada) → produce delivery by grade → deductions → interest → settlement bill → balance**
> plus cheque / promissory-note tracking, court-hearing reminders and GPS-based market rates.

Built by Atrivex Tech. Starts with arecanut (Karnataka) and grows to any crop through crop templates.

- **Platforms:** Android first, then iOS (one Flutter codebase)
- **Languages:** ಕನ್ನಡ Kannada · हिन्दी Hindi · English · தமிழ் Tamil · తెలుగు Telugu
- **Backend:** Firebase (Auth, Firestore, Cloud Functions, Storage, FCM), region `asia-south1` (Mumbai)
- **Pricing:** Free / Basic ₹499 pm / Premium ₹999 pm · yearly codes ₹4,999 / ₹9,999 — **all prices include 18% GST**

> **Name: Tulaa** (ತುಲಾ · तुला · துலா · తుల), a weighing scale, and the balance of an account.
> App ID `com.atrivex.cropyard`, activation codes `CYRD-…`. Brand sheet, taglines in 5 languages and store
> listing text are in [docs/NAMING.md](docs/NAMING.md).

## Folder layout

```
cropyard/
├── README.md                 ← you are here
├── docs/
│   ├── NAMING.md             brand name shortlist (5-language check)
│   ├── PRICING.md            plans, GST-inclusive prices, add-ons, activation-code rules
│   ├── FEATURES.md           full feature list by plan, incl. "missing" features, roadmap
│   └── ARCHITECTURE.md       stack, Firestore data model, security, offline, price pipeline
├── app/                      Flutter app (Android + iOS)
│   ├── pubspec.yaml
│   ├── l10n.yaml
│   ├── tool/add_dependencies.sh
│   └── lib/
│       ├── main.dart / app.dart / firebase_options.dart (placeholder)
│       ├── core/             config (brand, plans), theme, routing, locale, formatting
│       ├── l10n/             app_en / kn / hi / ta / te .arb
│       ├── shared/widgets/
│       └── features/         one folder per module (farmers, ledger, deliveries, …)
├── functions/                Cloud Functions (TypeScript) — the trusted server side
│   └── src/
│       ├── config/           brand, plans & limits (single source of truth), GST
│       ├── billing/          activation codes (generate / redeem), GST invoices
│       ├── ledger/           post entries, balances, interest calculation
│       ├── farmers/          add farmer (enforces plan limits)
│       ├── prices/           daily market-price fetch, nearest-market search
│       └── reminders/        hearing / cheque / due / plan-expiry notifications
├── data/
│   ├── crops/                crop templates (grades, units, quality fields, deductions)
│   └── markets/              APMC market master (lat/long) — how to build it
├── rules-tests/              Firestore security-rules tests (emulator)
├── admin/                    Atrivex admin panel (activation codes, subscriptions, resellers)
├── firebase.json
├── firestore.rules
├── firestore.indexes.json
└── storage.rules
```

## Getting started

### 1. Tools

- Flutter (stable) — https://docs.flutter.dev/get-started/install
- Node.js 22 + Firebase CLI: `npm i -g firebase-tools`
- FlutterFire CLI: `dart pub global activate flutterfire_cli`

### 2. Generate the native Android/iOS folders (one time)

The repo only contains `lib/`, config and assets. Create the platform folders without touching them:

```bash
cd cropyard/app
flutter create . --org com.atrivex --project-name cropyard --platforms android,ios
# → Android applicationId / iOS bundle id: com.atrivex.cropyard (cannot change after the first store upload)
```

### 3. Add packages (resolves the latest compatible versions)

```bash
cd cropyard/app
bash tool/add_dependencies.sh
```

### 4. Connect Firebase

```bash
cd cropyard/app
flutterfire configure --project <your-firebase-project-id>
```

This overwrites the placeholder `lib/firebase_options.dart`.
In the Firebase console: enable Authentication (Phone + Google), Firestore (asia-south1),
Storage, Cloud Messaging, App Check. Switch the project to the **Blaze** plan
(needed for Functions and Storage; free quotas still apply) and **set a budget alert**.

### 5. Run

```bash
cd cropyard/app
flutter gen-l10n
flutter run
```

### 6. Cloud Functions and security rules

```bash
cd cropyard/functions
npm install
npm test
```

```bash
cd cropyard/rules-tests
npm install
npm test
```

```bash
cd cropyard
firebase deploy --only functions,firestore,storage
```

Secrets (never commit them):

```bash
firebase functions:secrets:set CODE_PEPPER        # random string used to hash activation codes
firebase functions:secrets:set DATA_GOV_API_KEY   # data.gov.in key for market prices
```

## Status

**Project skeleton, verified:**

| Part | State | Checked by |
|---|---|---|
| Docs: naming, pricing (GST included), features by plan, architecture | ✅ | — |
| Cloud Functions: plans & limits, GST split, activation codes (generate / redeem / revoke), GST invoice numbers, `createMandi`, `addFarmer`, `setFarmerStatus`, `postLedgerEntry` (append-only, idempotent, day-close aware), interest engine, daily prices, daily reminders in 5 languages | ✅ builds | `npm test` in `functions/` — 36 tests |
| Firestore security rules | ✅ | `npm test` in `rules-tests/` (Firestore emulator, needs Java) — 13 tests |
| Flutter app shell: 5 languages, theme, navigation, plan gating, GPS nearby markets, activate-code screen, placeholder modules | ✅ | `flutter analyze` clean, `flutter test` — 10 tests (Flutter 3.50, `material_ui`) |
| Crop templates: arecanut, coffee, pepper, copra, dry chilli, turmeric | ✅ | — |

**Next (Phase 1):** sign-in + mandi setup screens, staff invites (function), farmer add/list, ledger entry
screen with offline outbox, deliveries + settlement bill PDF, cheques/court-case screens, market-rate
reading from Firestore, Excel export.

> Flutter 3.47+ moved Material widgets to the `material_ui` package, so the app imports
> `package:material_ui/material_ui.dart` and uses `GlobalMaterialLocalizations.delegates` from it.

> This folder lives inside the website repo for now. When the app gets its own repository,
> move it with `git subtree split --prefix=cropyard` to keep history.
