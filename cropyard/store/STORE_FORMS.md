# Store forms: answers for App Store Connect and Google Play Console

Same setup as Coffer. Listing text lives in `app/ios/fastlane/metadata` and `app/android/fastlane/metadata`
(fastlane deliver/supply layout). Screenshots are rendered from the real screens with
`flutter test tool/store_assets/render_test.dart` (in `app/`). The icon and feature graphic come from `branding/`.

Public pages (on atrivextech.com):

| Page | URL |
|---|---|
| Privacy policy | https://atrivextech.com/cropyard/privacy |
| Account deletion | https://atrivextech.com/cropyard/delete-account |
| Support | https://atrivextech.com/contact |
| Marketing | https://atrivextech.com/products |

Reviewers sign in with a **Firebase test phone number**: `+91 99999 00001`, OTP `123456`. Add it in Firebase Console →
Authentication → Sign-in method → Phone → *Phone numbers for testing*, then sign in once and create "Demo Traders"
with a few farmers, a delivery and a court case.

What the app actually collects (basis for every privacy answer below):

| Data | Where in the code | Why | Optional |
|---|---|---|---|
| Phone number, Firebase user ID | OTP sign-in, `users/{uid}` | account | no |
| Name (staff, farmers) | members, farmers | the mandi's records | no |
| Financial records (advances, bills, balances, cheques, buyer sales) | ledger, deliveries, cheques, sales | the app's purpose | no |
| Masked ID-card / court-document photos | farmer detail → Storage | records | yes |
| Court-case notes | courtCases | reminders | yes |
| Approximate location | geolocator on Market rates | nearest markets, **on device only, not stored** | yes (permission) |
| Push token | `users/{uid}.fcmTokens` | reminders | yes (permission) |
| Crash reports | Crashlytics (release builds) | fix crashes | no |

Not collected: contacts, SMS, advertising ID, browsing, health, payment cards. No ads, no tracking, no data sold or shared
(Firebase/Google is a processor).

---

## What CI does vs. what is set once by hand

| Item | How |
|---|---|
| iOS App ID + Push capability + "CropYard App Store CI" profile | **CI** (`fastlane signing` in `ios-release.yml`) |
| iOS build → TestFlight | **CI** (`ios-release.yml`) |
| iOS listing text, review notes, demo login, screenshots | **CI** (`ios-store-listing.yml`, fastlane deliver) |
| iOS App Privacy answers | **One command on a Mac** (`cd app/ios && APPLE_ID=you@… fastlane privacy`), or by hand from the table below |
| iOS app record, age rating, pricing, review contact | **By hand, once** (2 min, below) |
| Android AAB build | **CI** (`android-release.yml`, artifact on every run) |
| Android Internal testing upload | **CI** once `PLAY_SERVICE_ACCOUNT_JSON` is set. The **first** upload of a new app must be done by hand |
| Play listing text, icon, feature graphic, screenshots | **CI-ready** (`cd app/android && fastlane listing`) or paste by hand |
| Play Data safety, content rating, target audience, financial features, app access | **By hand, once** (answers below) |

---

## App Store Connect

**Create the app (once):** My Apps → **+** → New App → iOS · Name **CropYard** · Primary language **English (U.K.)** ·
Bundle ID **com.atrivex.cropyard** · SKU **CROPYARD-IOS-001** · Full access.
(If the bundle id isn't in the list yet, run the *iOS release* workflow once; `fastlane signing` registers it.)

**App Information**
- Name: CropYard. Subtitle: Mandi khata & market rates
- Category: Business (primary), Finance (secondary)
- Content rights: does not contain, show or access third-party content (market prices are public government data, shown with their source)
- Age rating: answer **None / No** to every question (no violence, no gambling, no unrestricted web access, no user-generated content shared publicly, no messaging between strangers, no ads) → **4+**

**Pricing and Availability**: Free, India (or all countries). **No in-app purchases.**
Paid plans are B2B subscriptions sold outside the app. The iOS app hides the activation-code field and shows no prices or purchase links (Guideline 3.1.1).

**App Privacy** (Data Not Used to Track You, for all):

| Apple data type | Linked to user | Purpose |
|---|---|---|
| Contact Info → Phone Number | Yes | App Functionality |
| Contact Info → Name | Yes | App Functionality |
| Financial Info → Other Financial Info | Yes | App Functionality |
| User Content → Photos or Videos | Yes | App Functionality |
| User Content → Other User Content | Yes | App Functionality |
| Diagnostics → Crash Data | No | App Functionality |

Location is **not collected** (used on the device only). Tracking: **No**. Same as `app/ios/Runner/PrivacyInfo.xcprivacy`
and `app/ios/fastlane/app_privacy_details.json`.

**Version 1.0** (uploaded by `ios-store-listing.yml`): en-GB and Hindi texts, 6.9" screenshots
(`app/ios/fastlane/screenshots/en-GB`), keywords, support/marketing/privacy URLs, copyright "2026 Atrivex Technology Private Limited".

**App Review Information**
- Sign-in required: **Yes** · user `9999900001` · password `123456` (from `metadata/review_information`)
- Notes: `app/ios/fastlane/metadata/review_information/notes.txt` (not a lender; B2B plans outside the app; account deletion path; optional location)
- Contact first/last name, phone, email: **the account owner enters these**

**Export compliance**: `ITSAppUsesNonExemptEncryption = false` in Info.plist (HTTPS only), so TestFlight builds need no manual answer.

**TestFlight**: internal testers (team members) get each processed build automatically once they're added to an internal
group. For external testers, Beta App Review uses the same demo login and notes.

---

## Google Play Console

**Create app (once):** Name "CropYard: Mandi Khata & Rates", default language **English (India) – en-IN**, App, Free.
Declarations: complies with Developer Program Policies and US export laws.

**Main store listing** (`app/android/fastlane/metadata/android/<locale>`: en-IN, hi-IN, kn-IN, ta-IN, te-IN): title,
short and full description; icon `images/icon.png` (512), feature graphic `images/featureGraphic.png` (1024×500),
phone screenshots `images/phoneScreenshots/1–6.png` (en-IN).
- App category: **Business**. Contact email: info@atrivextech.com. Website: https://atrivextech.com/products

**App content**
- Privacy policy: https://atrivextech.com/cropyard/privacy
- App access: *All or some functionality is restricted* → add instructions: "Sign in with mobile number 9999900001 and OTP 123456 (test number). The account owns the sample mandi 'Demo Traders'."
- Ads: **No, my app does not contain ads**
- Content rating (IARC): category *Utility, Productivity, Communication, or Other*. Answer **No** to everything → Everyone / PEGI 3
- Target audience: **18 and over** only; not designed to appeal to children
- News app: No · COVID-19 app: No · Government app: **No** (shows public government prices; not affiliated) · Health: none
- **Financial features**: the app is **not** a loan, payment, banking or crypto app. It is bookkeeping for agricultural traders that records trade advances, and no money moves through it. Select **"My app doesn't provide any of these financial features"**. If asked for detail: *"Business ledger for agricultural traders; does not offer, arrange or originate loans; processes no payments."*
- Advertising ID: **No**
- Data deletion: in-app (Settings → Delete my account) + web https://atrivextech.com/cropyard/delete-account

**Data safety**
- Collects data: Yes · Shares with third parties: **No** · Encrypted in transit: Yes · Users can request deletion: Yes

| Play data type | Collected | Required? | Purposes |
|---|---|---|---|
| Personal info → Name | Yes | Required | App functionality, Account management |
| Personal info → Phone number | Yes | Required | App functionality, Account management |
| Personal info → User IDs | Yes | Required | Account management |
| Financial info → Other financial info | Yes | Required | App functionality |
| Photos and videos → Photos | Yes | Optional | App functionality |
| App activity → Other user-generated content | Yes | Optional | App functionality |
| App info and performance → Crash logs | Yes | Required | App functionality |
| Device or other IDs | Yes | Optional | App functionality (push notifications) |
| Location → Approximate | **No** | — | used on device only |

**Release → Internal testing**
1. Testers: create a list (your team's Gmail addresses) → copy the opt-in link to testers.
2. **First release (by hand):** run *Android release* in GitHub Actions → download artifact `cropyard-aab-N` →
   Internal testing → Create release → upload `app-release.aab` → Play App Signing: **accept** → release notes `changelogs/1.txt` → Roll out.
3. Later releases: CI uploads to Internal testing automatically when `PLAY_SERVICE_ACCOUNT_JSON` is set
   (Play Console → Setup → API access → service account with *Release manager* on this app).
