# Brand name shortlist

Goal: modern and short, but rooted in local culture, and meaningful across all five launch
languages: **Kannada, Hindi, English, Tamil, Telugu**. It must not be tied to one crop.

"Not found" below only means a web/app-store search found no app with that name. It is **not**
trademark clearance. Before deciding, check:

1. IP India trademark search, classes **9** (software), **36** (financial/ledger), **42** (SaaS)
2. Google Play and App Store
3. Domains: `.in`, `.app`, `.com`
4. Instagram / YouTube / WhatsApp Business handles

## Names already taken (avoid)

MandiMitra, MandiSetu, Fasal Saathi, Vyapar Khata, **CropCircle** (an existing mandi-price app),
Saakh (B2B credit app), eSuggi (farm marketplace), Kaata (ledger app), Namma Sandhai (Tamil market app).

## Shortlist

| # | Name | Kannada | Hindi | Tamil | Telugu | Why it works | Risk |
|---|------|---------|-------|-------|--------|--------------|------|
| 1 | **Tulaa** ⭐ | ತುಲಾ — scale, Libra | तुला — scale, Libra | துலாம் — Libra/scale | తుల — scale, Libra | Everyone knows the word from the zodiac. It means both the **weighing scale** on the mandi floor and the account **balance**. Short and easy to say in all five languages. | Common word; needs a distinct logo and wordmark. No app found. |
| 2 | **Raasi** | ರಾಶಿ — heap of produce; arecanut grade | राशि — amount of money; zodiac | ராசி — luck, zodiac | రాశి — heap; zodiac | Several meanings at once: a heap of harvest, an amount of money, good luck, and the best-known arecanut grade. | Very common word and personal name; harder to trademark. |
| 3 | **Saraku** | ಸರಕು — goods/commodity; arecanut grade | — | சரக்கு — goods | సరుకు — goods | Strong trade meaning in all three southern languages. | Little meaning in Hindi. In Tamil slang "sarakku" can also mean liquor. |
| 4 | **Santhe** | ಸಂತೆ — weekly market | (haat) | சந்தை — market | సంత — market | Feels like a village market. | Hindi users won't recognise it; a Tamil "Sandhai" app already exists. |
| 5 | **Dhara** | ದರ — price/rate | दर — rate; धरा — earth | — | ధర — price | Means both price and earth. | **Dhara** is a well-known edible-oil brand. No meaning in Tamil. |

### Modern "CropCircle-style" combinations

If you want an English-startup feel with a local root:

- **Tulaa** in a lowercase wordmark (`tulaa`) with a scale-balance icon, plus a **"Mandi" / "Khata"** descriptor in the store title
  → Play Store title: *"Tulaa – Mandi Khata & Market Rates"*
- **RaasiBook** / **Raasi.app**
- **SantheOne**
- **TulaLoop** (the loop from advance → harvest → settlement)

## Recommendation

**Tulaa** as the brand. It works in all five languages, isn't tied to one crop, and the scale image suits
both the produce weighing and the money balance. The domain could be `tulaa.app`, `tulaa.in` or `gettulaa.com`.
Present it as **"Tulaa by Atrivex"** so it carries the company brand, like AtriEstates does.

### Tagline: "Every kilo, every rupee — balanced."

The four translations below need checking by native speakers before release.

| Language | Tagline |
|----------|---------|
| English | Every kilo, every rupee — balanced. |
| ಕನ್ನಡ | ಪ್ರತಿ ಕಿಲೋ, ಪ್ರತಿ ರೂಪಾಯಿ — ಸರಿಯಾದ ಲೆಕ್ಕ |
| हिन्दी | हर किलो, हर रुपया — पूरा हिसाब |
| தமிழ் | ஒவ்வொரு கிலோவும், ஒவ்வொரு ரூபாயும் — சரியான கணக்கு |
| తెలుగు | ప్రతి కిలో, ప్రతి రూపాయి — సరైన లెక్క |

## Changing the name later

The name appears in only these places:

- `app/lib/core/config/brand.dart`
- `appName` in `app/lib/l10n/app_*.arb`
- `functions/src/config/brand.ts` (also the activation-code prefix, e.g. `TULA-P12-…`)
- The Android `applicationId` / iOS bundle id, which are set when you run `flutter create --org com.atrivex`. **Decide the name before the first store upload**, because the id can't change after that.
