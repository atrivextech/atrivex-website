# App Store submission: CropYard (iOS)

Everything App Store Connect asks for, ready to paste. The iOS project is in `app/ios`
(bundle id `com.atrivex.cropyard`, iOS 15+, privacy manifest included).
The build itself must be done on a Mac with Xcode (see `RELEASE_CHECKLIST.md`).

## App information

| Field | Value |
|---|---|
| Name | **CropYard** |
| Subtitle (≤ 30) | Mandi khata & market rates |
| Bundle ID | com.atrivex.cropyard |
| SKU | CROPYARD-IOS-001 |
| Primary category | Business |
| Secondary category | Finance |
| Content rights | Does not contain third-party content (market prices are public government data, shown with their source) |
| Age rating | 4+ (no objectionable content). Answer "No" to every question, including gambling and unrestricted web access |
| Price | Free |
| In-app purchases | None |
| Privacy policy URL | https://atrivextech.com/cropyard/privacy |
| Support URL | https://atrivextech.com/contact |
| Marketing URL | https://atrivextech.com/products |
| Copyright | © 2026 Atrivex Technology Private Limited |

## Version text

**Promotional text (≤ 170)**
> The digital khata for mandis: farmer advances, crop bills by grade, interest, court-date reminders and market rates — in Kannada, Hindi, English, Tamil and Telugu.

**Keywords (≤ 100)**
`mandi,khata,farmer,arecanut,adike,apmc,ledger,crop,rates,trader,supari,kisan,patti,bill`

**Description (English)**
> CropYard is the digital khata for agricultural traders (mandis) and the farmers they work with.
>
> FOR MANDI OWNERS AND STAFF
> • Farmer accounts: advances, repayments and balances that always add up
> • Produce received by grade (e.g. arecanut Rashi, Chali, Bette): bags, weight, moisture, rate
> • Settlement bills (patti) with deductions, shared on WhatsApp as an image or PDF, or printed
> • Interest the way mandis quote it: ₹ per ₹100 per month, interest-free days, penalty rate
> • Security cheques, promissory notes and court cases, with hearing reminders
> • Cash book and day close, expenses, Excel export and import
> • Staff with permissions, so ID cards and court cases stay private
> • Godown stock, buyers and sales (Premium)
>
> FOR FARMERS (FREE)
> • See your balance and statement from your mandi
> • Confirm or question entries
> • Rates sent by your mandi and market rates near you
>
> MARKET RATES
> • Daily mandi prices near you (approximate location, never stored), or search any market
>
> Works in ಕನ್ನಡ, हिन्दी, English, தமிழ் and తెలుగు. Built in Bengaluru by Atrivex Technology.

**Description in other languages:** App Store Connect lists Hindi, and newer versions also list Kannada, Tamil and Telugu.
Add each one that is available, using the matching Play Store descriptions in `PLAY_STORE.md`.

## App Privacy ("nutrition label")

Tracking: **No**. Data collected, all **linked to the user** and used **only for App Functionality** unless noted:

| Data type | Collected | Notes |
|---|---|---|
| Contact info → Phone number | Yes | OTP sign-in; farmers' numbers entered by their mandi |
| Contact info → Name | Yes | Account and farmer records |
| Financial info → Other financial info | Yes | Advances, bills, balances, cheques |
| User content → Photos | Yes | Masked ID-card and court-document photos |
| User content → Other user content | Yes | Court-case notes |
| Diagnostics → Crash data | Yes, **not linked** | Firebase Crashlytics |
| Location | **No** | Approximate location is used on the device to find nearby markets and is never sent or stored |
| Identifiers / usage data / advertising | No | No analytics or ad SDKs |

This matches `app/ios/Runner/PrivacyInfo.xcprivacy`.

## Export compliance

`ITSAppUsesNonExemptEncryption = NO` is set in Info.plist: the app uses only standard HTTPS/TLS.

## App Review information

**Sign-in required.** Provide a test number so the reviewer doesn't need a real SMS:

1. In Firebase Console → Authentication → Sign-in method → Phone → **Phone numbers for testing**, add
   `+91 99999 00001` with code `123456`.
2. Sign in once with it, create a demo mandi ("Demo Traders", Karnataka, arecanut), add 2–3 farmers, a delivery and a court case.
3. In App Store Connect → App Review Information → Sign-in required: username **9999900001**, password **123456**.

**Notes for the reviewer** (paste):
> CropYard is a bookkeeping app for agricultural traders ("mandis") in India and their farmers. Sign in with the demo mobile number above; the OTP is fixed for review.
>
> • The app records trade advances and crop settlements between a mandi and its farmers. It does not offer, arrange or originate loans, and does not move money.
> • Paid plans are business subscriptions sold by Atrivex directly to mandi businesses (B2B, with GST invoices) outside the app. The iOS app has no purchase screens, prices or links to purchase. It shows the plan linked to the business account.
> • Account deletion: Settings → Delete my account.
> • Location is optional: "Use my location" on Market rates finds nearby mandis; the location is not stored.
> • Languages: Kannada, Hindi, English, Tamil, Telugu (chosen on first launch).

## Screenshots (required: 6.9" iPhone; 13" iPad only if iPad is supported)

The iPhone-only setting is recommended (`TARGETED_DEVICE_FAMILY = 1` in Xcode) so iPad screenshots are not needed.
Take them on the demo mandi in the iOS Simulator (iPhone 16 Pro Max):

1. Home dashboard (outstanding, today's advances, hearings)
2. Farmer page (balance, interest, statement)
3. New delivery with grades and live total
4. Settlement bill (in Kannada)
5. Court cases with next hearing
6. Market rates near you

## Risks to watch

- **Guideline 3.1.1 (payments):** the activation-code field is hidden on iOS on purpose (`activate_code_screen.dart`),
  and there is no price or purchase link. If review still asks for in-app purchase, the fallback is to add
  StoreKit subscriptions for iOS only.
- **Guideline 5.1.1 (data):** farmer data is entered by mandis. The privacy policy explains the mandi's responsibility for consent,
  and the app requires a consent tick when adding a farmer.
