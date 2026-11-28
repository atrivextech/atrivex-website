# CropYard

**Your market yard, in your pocket.**

The digital khata for agricultural traders (mandis) and the farmers they work with. It covers the whole loop that
lives in paper books today:

> **advance (mungada) → produce delivery by grade → deductions → interest → settlement bill → balance**
> plus cheques and promissory notes, court-hearing reminders, cash book and day close, godown stock and buyers,
> and GPS market rates. Farmers get their own free view.

By Atrivex Technology. Arecanut first (Karnataka), any crop through crop templates.

- **Platforms:** Android and iOS (Flutter 3.50, `material_ui`)
- **Languages:** ಕನ್ನಡ · हिन्दी · English · தமிழ் · తెలుగు
- **Backend:** Firebase (Phone Auth, Firestore, Cloud Functions, Storage, FCM, App Check, Crashlytics), region `asia-south1`
- **Pricing:** Free / Basic ₹499 pm / Premium ₹999 pm · yearly codes ₹4,999 / ₹9,999, **GST included** (`docs/PRICING.md`)

## What's in the repo

```
cropyard/
├── app/                 Flutter app (android/ + ios/ projects, icons, permissions, privacy manifest)
│   └── lib/
│       ├── core/        config (brand, plans), session, routing, theme, locale, security (app lock), formatting
│       ├── data/        models, Firestore repo, Cloud Function API, offline outbox, crop templates
│       ├── features/    auth · onboarding · dashboard · farmers · deliveries & bills · cheques · court cases ·
│       │                expenses · day book · day close · stock & buyers · reports & Excel · market rates ·
│       │                farmer app · settings & staff · activation codes
│       └── l10n/        app_en / kn / hi / ta / te .arb
├── functions/           Cloud Functions (TypeScript): every money and plan-limited write
├── firestore.rules      security rules (plan limits enforced here too)
├── storage.rules
├── firestore.indexes.json
├── rules-tests/         security-rules tests against the Firestore emulator
├── data/                crop templates, market master
├── branding/            logo sources and exports
├── store/               STORE_FORMS.md (every questionnaire answer), RELEASE_CHECKLIST.md
├── .github/workflows/   CI, iOS → TestFlight, iOS listing (fastlane), Android → Play internal testing
├── admin/               Atrivex admin panel (planned)
└── docs/                naming/brand sheet, pricing, features by plan, architecture
```

## Features (all implemented)

| Area | What works |
|---|---|
| Sign-in | Mobile number + OTP for owners, staff and farmers. Language chosen on first launch |
| Onboarding | "I run a mandi" → mandi setup (state, GSTIN, main crop) with a 30-day Premium trial. Farmers are linked automatically by their verified number |
| Farmers | List, search, totals; add with consent; archive/reactivate; Excel import with opening balances (plan limits enforced on the server) |
| Ledger | Advance, repayment, interest, adjustment, reversal. Append-only and idempotent, with an **offline outbox**. Statement with interest from the server's engine (₹ per ₹100 per month, interest-free days, penalty rate) |
| Deliveries | Multi-grade entry (bags, gross, tare, sample, moisture, rate) with live preview; server settles the bill and credits the farmer |
| Bills | Rendered in the user's language and shared as an image (WhatsApp) or PDF, or printed |
| Recovery | Cheques/promissory notes; court cases (§138 / civil / other, CNR, advocate, fees, next hearing, eCourts link); daily push reminders |
| Cash | Day book, cash book, day close (locks the day on the server), expenses |
| Premium trading | Godown stock from settled deliveries, buyers, sales from stock, buyer payments |
| Market rates | Nearby markets by GPS (not stored) or search; daily prices from the nightly fetch; Premium "send today's rate" push to farmers |
| Farmer app | Balance and statement from each mandi, confirm or question advances, mandi rates, market rates |
| Staff | Invite by mobile with role and permissions (ID cards, court cases, interest, day close, export), remove |
| Plans | Free/Basic/Premium limits enforced in functions and security rules; activation codes (`CYRD-…`) with GST invoices; read-only after expiry |
| Trust & privacy | Masked ID cards (last 4 + compressed photo, permission-gated), app lock (biometric/PIN), account deletion, Excel export of all data |

## Quality checks (run in this repo)

| Suite | Command | Result |
|---|---|---|
| Cloud Functions unit tests | `cd functions && npm test` | 44 passing |
| Security rules (Firestore emulator, needs Java) | `cd rules-tests && npm install && npm test` | 17 passing |
| Flutter analyzer | `cd app && flutter analyze` | no issues |
| Flutter tests (incl. bill rendered in all 5 languages, every module opening) | `cd app && flutter test` | 20 passing |
| Website (privacy + delete-account pages) | `npx tsc --noEmit` at repo root | passing |

Release builds run in GitHub Actions (`macos-26` for iOS, `ubuntu-latest` for Android).

## Going live

Same pipeline as Coffer. Follow **`store/RELEASE_CHECKLIST.md`**: Firebase project, GitHub secrets (the App Store Connect
key and distribution certificate are shared with Coffer), then run the **iOS release (TestFlight)**, **iOS store listing** and
**Android release (Play internal testing)** workflows. All questionnaire answers are in `store/STORE_FORMS.md`.
Store screenshots: `cd app && flutter test tool/store_assets/render_test.dart`.

> This folder lives inside the website repo for now. To give the app its own repository with history:
> `git subtree split --prefix=cropyard -b cropyard-only`.
