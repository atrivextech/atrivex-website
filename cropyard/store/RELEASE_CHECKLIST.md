# Release checklist: from this repo to the stores

These steps need **your** accounts (Google Cloud/Firebase, Apple Developer, Google Play) and, for iOS, **a Mac with Xcode**.
Everything in the repository is ready; nothing below requires code changes.

## 1. Firebase project (≈ 30 min, once)

1. Create a Firebase project, e.g. `cropyard-prod`. Switch it to **Blaze** and set a **budget alert** (e.g. ₹2,000/month).
2. **Firestore**: create the database in **asia-south1 (Mumbai)**, production mode.
3. **Storage**: create the default bucket (asia-south1).
4. **Authentication → Phone**: enable it. Add the review test number `+91 99999 00001` / `123456`.
5. **App Check**: register the Android app (Play Integrity) and the iOS app (App Attest).
6. **Cloud Messaging (iOS)**: upload an **APNs auth key** (.p8) from your Apple Developer account.

## 2. Connect the app

```bash
dart pub global activate flutterfire_cli
```

```bash
cd cropyard/app
flutterfire configure --project cropyard-prod --platforms android,ios
```

This writes `lib/firebase_options.dart`, `android/app/google-services.json` and `ios/Runner/GoogleService-Info.plist`,
and adds the Google services Gradle plugin.

**iOS phone sign-in** needs the app's URL scheme. In Xcode → Runner → Info → URL Types, add the
**Encoded App ID** shown in Firebase Console → Project settings → your iOS app (`app-1-…-ios-…`).

## 3. Backend

```bash
npm i -g firebase-tools
```

```bash
firebase login
```

```bash
cd cropyard
cp .firebaserc.example .firebaserc
```

Edit `.firebaserc` and set your project id, then:

```bash
firebase functions:secrets:set CODE_PEPPER
```

```bash
firebase functions:secrets:set DATA_GOV_API_KEY
```

```bash
cd cropyard/functions && npm ci && npm test
```

```bash
cd cropyard && firebase deploy --only firestore:rules,firestore:indexes,storage,functions
```

```bash
gcloud auth application-default login
```

```bash
cd cropyard/functions && GCLOUD_PROJECT=cropyard-prod node scripts/seed.mjs
```

Make yourself an Atrivex admin (needed to generate activation codes). Your UID is in Firebase Console → Authentication:

```bash
cd cropyard/functions && GCLOUD_PROJECT=cropyard-prod node -e "require('firebase-admin').initializeApp();require('firebase-admin/auth').getAuth().setCustomUserClaims(process.argv[1],{admin:true}).then(()=>console.log('ok'))" <YOUR_UID>
```

## 4. Android release

Create the upload key once and keep it safe (losing it means you can't update the app):

```bash
keytool -genkey -v -keystore ~/cropyard-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Create `cropyard/app/android/key.properties` (git-ignored):

```
storeFile=/Users/you/cropyard-upload.jks
storePassword=…
keyAlias=upload
keyPassword=…
```

```bash
cd cropyard/app && flutter build appbundle --release
```

Upload `build/app/outputs/bundle/release/app-release.aab` to Play Console → Internal testing. Fill in the listing from `PLAY_STORE.md`.

## 5. iOS release (on a Mac)

1. Apple Developer → Identifiers: create `com.atrivex.cropyard` with **Push Notifications** enabled.
2. App Store Connect → New App: name **CropYard**, bundle id `com.atrivex.cropyard`, SKU `CROPYARD-IOS-001`.
3. Open `cropyard/app/ios/Runner.xcworkspace` in Xcode. Under Signing & Capabilities, choose your team and add **Push Notifications** and **Background Modes → Remote notifications**.
   Set Deployment → iPhone only.
4. Build and upload:

```bash
cd cropyard/app && flutter build ipa --release
```

Then open `build/ios/ipa/*.ipa` with **Transporter** (or Xcode Organizer) and upload.

5. TestFlight → install on a real iPhone. Check: OTP sign-in, push reminders, camera, location, bill sharing.
6. Fill in App Store Connect from `APP_STORE.md` (privacy answers, review notes with the demo number, screenshots) → **Submit for review**.

## 6. Before going live

- [ ] Native speakers have checked all Kannada, Hindi, Tamil and Telugu text (`app/lib/l10n/*.arb`, `store/*.md`, bill)
- [ ] Arecanut grade names confirmed with pilot mandis (`data/crops/arecanut.json`)
- [ ] Lawyer has reviewed the advance/interest wording and recovery features (Karnataka Money-Lenders Act, Micro Loan Act 2025)
- [ ] CA has confirmed the SAC code (`functions/src/config/brand.ts → SELLER.sac`)
- [ ] data.gov.in API access approved and the resource id confirmed (`functions/src/prices/sources/dataGovIn.ts`)
- [ ] Market master list with coordinates uploaded (`data/markets/markets.json` → `seed.mjs`)
- [ ] `ENFORCE_APP_CHECK` left at its default (true) in production
- [ ] Privacy and delete-account pages are live on atrivextech.com (`/cropyard/privacy`, `/cropyard/delete-account`)
