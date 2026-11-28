# Brand sheet: CropYard ✅ final

| | |
|---|---|
| **Name** | **CropYard** (one word, capital C and Y) |
| **Tagline** | **Your market yard, in your pocket.** |
| **Meaning** | "Market yard" / "APMC yard" is the word farmers and traders across India already use for the mandi. *Crop* + *Yard* = every crop, one yard. |
| **One-liner** | The digital khata for mandis and farmers: advances, crop bills by grade, interest, court-date reminders and market rates. |
| **App ID** | `com.atrivex.cropyard` (Android and iOS; cannot change after the first store upload) |
| **Activation codes** | `CYRD-B12-XXXX-XXXX` / `CYRD-P12-XXXX-XXXX` |
| **Invoice series** | `CYD/2026-27/000001` |
| **Store title** | CropYard: Mandi Khata & Rates |
| **Company** | Atrivex Technology Private Limited |

## Name and tagline in the 5 languages

⚠️ A native speaker must check these before print or store release.

| Language | App name on the phone | Tagline |
|---|---|---|
| English | CropYard | Your market yard, in your pocket. |
| ಕನ್ನಡ | ಕ್ರಾಪ್‌ಯಾರ್ಡ್ | ನಿಮ್ಮ ಮಾರುಕಟ್ಟೆ ಯಾರ್ಡ್, ನಿಮ್ಮ ಕೈಯಲ್ಲೇ |
| हिन्दी | क्रॉपयार्ड | आपका मंडी यार्ड, आपकी जेब में |
| தமிழ் | க்ராப்யார்டு | உங்கள் சந்தை யார்டு, உங்கள் கையில் |
| తెలుగు | క్రాప్‌యార్డ్ | మీ మార్కెట్ యార్డ్, మీ చేతిలోనే |

## Logo (`branding/`)

A sunrise over a market-yard field, with **paddy, arecanut and chilli** growing together (many crops, one yard).
The palette is bright and warm, chosen to stand out to farmers on a crowded home screen.

| File | Use |
|---|---|
| `logo/cropyard-icon.svg` / `cropyard-icon-1024.png` | Master app icon (square; stores apply their own corner mask) |
| `logo/cropyard-icon-rounded.svg` / `-512.png` | Web, documents, the in-app logo |
| `logo/cropyard-logo-horizontal.svg` / `.png` | Icon + wordmark + tagline (letterheads, website, bills) |
| `logo/android-adaptive-foreground.png` / `-background.png` | Android adaptive icon layers |
| `logo/play-store-icon-512.png` | Google Play listing icon |
| `logo/play-feature-graphic.png` | Google Play feature graphic (1024×500) |

Regenerate everything with `python3 make_logo.py && node render.js` (in `branding/`), then the app icons with
`dart run flutter_launcher_icons` (in `app/`).

| Colour | Hex | Use |
|---|---|---|
| Field green | `#1B7F3B` | Primary, "Crop" in the wordmark |
| Harvest gold | `#E08A00` | Accent, "Yard" in the wordmark |
| Sun | `#FFB300` | Illustration |
| Chilli red | `#E53935` | Illustration only |

The wordmark font is Inter ExtraBold.

## Domains (checked 28 Nov 2026)

`cropyard.app` is available (`cropyard.com` is taken). Also check `cropyard.in` at an Indian registrar.
Until then the app's legal pages live at `atrivextech.com/cropyard/…`.

## Names considered before

Tulaa (defunct Kenyan agri-fintech with the same name), Dhanya, CropChakra, Mandiyo, CropClan, CropBridge, Raasi.
CropCircle was rejected: an existing Google Play mandi-price app already uses it.
