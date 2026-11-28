# Release checklist: TestFlight and Play internal testing

Same pipeline as Coffer: GitHub Actions builds and uploads, using the team's existing App Store Connect API key and
Apple Distribution certificate. You do the few steps that need your logins; everything else is in the repo.
All questionnaire answers are in **`STORE_FORMS.md`**.

## 0. Put CropYard in its own private repository (recommended)

Coffer, DocLync and AtriWork each have their own private repo. CropYard currently sits in the **public** website repo
on a branch. Create an empty **private** repo `atrivextech/cropyard` (no README) and tell Claude, which will push this folder
there with history (`git subtree split --prefix=cropyard`). The workflows in `.github/workflows` expect `cropyard/` to be
the repository root.

## 1. Firebase project (once, ≈ 20 min, your Google login)

1. Firebase Console → Add project **cropyard-atrivex** → switch to **Blaze**, set a budget alert (e.g. ₹2,000/month).
2. Firestore: create in **asia-south1 (Mumbai)**. Storage: create default bucket (asia-south1).
3. Authentication → Phone: enable. Add test number **+91 99999 00001 / 123456**.
4. Add apps: Android `com.atrivex.cropyard`, iOS `com.atrivex.cropyard`. Note the iOS **Encoded App ID** (`app-1-…-ios-…`).
5. Cloud Messaging → Apple app configuration: upload the team's **APNs auth key** (.p8). The one already used for Coffer works.
6. On your computer:

```bash
dart pub global activate flutterfire_cli
```

```bash
cd cropyard/app && flutterfire configure --project cropyard-atrivex --platforms android,ios
```

The new `lib/firebase_options.dart` is the value of the `FIREBASE_OPTIONS_DART` secret.
Don't commit real keys to the public repo.

7. Deploy the backend:

```bash
cd cropyard && cp .firebaserc.example .firebaserc
```

```bash
firebase functions:secrets:set CODE_PEPPER
```

```bash
firebase deploy --only firestore:rules,firestore:indexes,storage,functions
```

```bash
cd cropyard/functions && GCLOUD_PROJECT=cropyard-atrivex node scripts/seed.mjs
```

## 2. GitHub secrets (repo → Settings → Secrets and variables → Actions)

| Secret | Value | Source |
|---|---|---|
| `APP_STORE_CONNECT_KEY_ID` | API key ID | **same as Coffer** |
| `APP_STORE_CONNECT_ISSUER_ID` | Issuer ID | **same as Coffer** |
| `APP_STORE_CONNECT_KEY_P8` | AuthKey_XXXX.p8 text | **same as Coffer** |
| `IOS_DIST_P12_BASE64` | Apple Distribution .p12 (base64) | **same as Coffer** |
| `IOS_DIST_P12_PASSWORD` | .p12 password | **same as Coffer** |
| `FIREBASE_OPTIONS_DART` | contents of `app/lib/firebase_options.dart` | step 1.6 |
| `FIREBASE_IOS_ENCODED_APP_ID` | `app-1-…-ios-…` | step 1.4 |
| `ANDROID_UPLOAD_KEYSTORE_BASE64` | base64 of a new upload keystore | step 4 |
| `ANDROID_KEYSTORE_PASSWORD` / `ANDROID_KEY_ALIAS` / `ANDROID_KEY_PASSWORD` | keystore details | step 4 |
| `PLAY_SERVICE_ACCOUNT_JSON` | Play API service account key (optional) | step 5.3 |

## 3. TestFlight

1. App Store Connect → **New App** (details in `STORE_FORMS.md`). If the bundle id isn't offered yet, run step 3.2 once first.
2. GitHub → Actions → **iOS release (TestFlight)** → Run workflow. About 20 min on `macos-26`.
3. GitHub → Actions → **iOS store listing** → Run workflow. This uploads texts, review notes, demo login and screenshots.
4. App Store Connect: App Privacy (or `APPLE_ID=you@… fastlane privacy` on a Mac), age rating 4+, price Free, review contact.
5. TestFlight → Internal Testing → add a group with your team → the processed build appears for them.

## 4. Android upload key (once)

```bash
keytool -genkey -v -keystore cropyard-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

```bash
base64 -w0 cropyard-upload.jks
```

Store the .jks and passwords safely (losing them means you can't update the app). The base64 output is
`ANDROID_UPLOAD_KEYSTORE_BASE64`.

## 5. Play internal testing

1. Play Console → **Create app** and fill in **App content** (answers in `STORE_FORMS.md`).
2. GitHub → Actions → **Android release (Play internal testing)** → Run → download the `cropyard-aab-N` artifact →
   Internal testing → Create release → upload → accept Play App Signing → Roll out → share the opt-in link with testers.
3. Optional: Setup → API access → create a service account with *Release manager* for this app → add its JSON key as
   `PLAY_SERVICE_ACCOUNT_JSON`. Every later run then uploads to Internal testing by itself.

## Before public release

- [ ] Native speakers check Kannada, Hindi, Tamil, Telugu (`app/lib/l10n/*.arb`, fastlane metadata)
- [ ] Pilot mandis confirm arecanut grade names (`data/crops/arecanut.json`)
- [ ] Lawyer reviews advance/interest wording (Karnataka Money-Lenders Act, Micro Loan Act 2025)
- [ ] CA confirms the SAC code (`functions/src/config/brand.ts → SELLER.sac`)
- [ ] data.gov.in API access approved (`DATA_GOV_API_KEY` secret, resource id)
- [ ] Market master with coordinates seeded (`data/markets/markets.json`)
- [ ] Website pages live: `/cropyard/privacy`, `/cropyard/delete-account`
