# Google Play submission: CropYard (Android)

Package `com.atrivex.cropyard`, minSdk 23. Upload an **App Bundle** (`flutter build appbundle`) signed with your upload key
(`android/key.properties`, see `RELEASE_CHECKLIST.md`). Use Play App Signing.

## Store listing

| Field | Value |
|---|---|
| App name (≤ 30) | **CropYard: Mandi Khata & Rates** |
| Category | Business |
| Contact email | info@atrivextech.com |
| Website | https://atrivextech.com/products |
| Privacy policy | https://atrivextech.com/cropyard/privacy |
| Graphics | Icon `branding/logo/play-store-icon-512.png` · Feature graphic `branding/logo/play-feature-graphic.png` (1024×500) |

### Short and full descriptions

| Language | Short description (≤ 80) |
|---|---|
| English (en-IN) | Farmer advances, crop bills, interest & market rates for mandis. 5 languages. |
| Kannada (kn-IN) | ರೈತರ ಮುಂಗಡ, ಬೆಳೆ ಬಿಲ್, ಬಡ್ಡಿ, ಮಾರುಕಟ್ಟೆ ದರ — ಮಂಡಿಗಳಿಗೆ ಡಿಜಿಟಲ್ ಲೆಕ್ಕ |
| Hindi (hi-IN) | किसान एडवांस, फसल बिल, ब्याज और मंडी भाव — मंडियों के लिए डिजिटल खाता |
| Tamil (ta-IN) | விவசாயி முன்பணம், பயிர் பில், வட்டி, சந்தை விலை — மண்டிகளுக்கான டிஜிட்டல் கணக்கு |
| Telugu (te-IN) | రైతు అడ్వాన్సులు, పంట బిల్లులు, వడ్డీ, మార్కెట్ ధరలు — మండీల కోసం డిజిటల్ ఖాతా |

**Full description:** use the English text in `APP_STORE.md`. For the other languages, start from this core paragraph
(a native speaker must review each one before publishing):

- **ಕನ್ನಡ:** ಕ್ರಾಪ್‌ಯಾರ್ಡ್ ಮಂಡಿ ವ್ಯಾಪಾರಿಗಳು ಮತ್ತು ರೈತರಿಗಾಗಿ ಡಿಜಿಟಲ್ ಲೆಕ್ಕ ಪುಸ್ತಕ. ರೈತರ ಮುಂಗಡ, ಮರುಪಾವತಿ, ದರ್ಜೆವಾರು ಸರಕು (ರಾಶಿ, ಚಾಲಿ, ಬೆಟ್ಟೆ), ಪಟ್ಟಿ ಬಿಲ್, ಬಡ್ಡಿ, ಚೆಕ್ ಮತ್ತು ನ್ಯಾಯಾಲಯ ದಿನಾಂಕದ ಜ್ಞಾಪನೆ, ಹತ್ತಿರದ ಮಾರುಕಟ್ಟೆ ದರ — ಎಲ್ಲವೂ ಒಂದೇ ಆ್ಯಪ್‌ನಲ್ಲಿ. ರೈತರಿಗೆ ಉಚಿತ.
- **हिन्दी:** क्रॉपयार्ड मंडी व्यापारियों और किसानों के लिए डिजिटल खाता बही है। किसान एडवांस, वापसी, ग्रेड के हिसाब से माल आवक, हिसाब पट्टी, ब्याज, चेक और अदालत की तारीख की याद, और नज़दीकी मंडी भाव — सब एक ऐप में। किसानों के लिए मुफ़्त।
- **தமிழ்:** க்ராப்யார்டு மண்டி வியாபாரிகளுக்கும் விவசாயிகளுக்குமான டிஜிட்டல் கணக்குப் புத்தகம். முன்பணம், திருப்பிச் செலுத்துதல், தரவாரியான சரக்கு வரவு, கணக்கு பட்டி, வட்டி, காசோலை மற்றும் நீதிமன்ற தேதி நினைவூட்டல், அருகிலுள்ள சந்தை விலைகள் — அனைத்தும் ஒரே ஆப்பில். விவசாயிகளுக்கு இலவசம்.
- **తెలుగు:** క్రాప్‌యార్డ్ మండీ వ్యాపారులు మరియు రైతుల కోసం డిజిటల్ ఖాతా పుస్తకం. అడ్వాన్సులు, తిరిగి చెల్లింపులు, గ్రేడ్ వారీ సరుకు రాక, లెక్క పట్టీ, వడ్డీ, చెక్ మరియు కోర్టు తేదీ గుర్తింపులు, సమీప మార్కెట్ ధరలు — అన్నీ ఒకే యాప్‌లో. రైతులకు ఉచితం.

## App content declarations

| Section | Answer |
|---|---|
| **Ads** | No ads |
| **App access** | Restricted. Instructions: test number `9999900001`, OTP `123456`. Configure it in Firebase Auth → Phone numbers for testing |
| **Content rating** | IARC questionnaire: Reference/Business/Productivity app, no violence, gambling, user-to-user chat or location sharing → rated Everyone / 3+ |
| **Target audience** | 18 and over |
| **News app** | No |
| **Government app** | No (it shows public government market prices but is not affiliated with any government) |
| **Financial features** | Declare that the app **does not provide personal loans** and is not a lender. It is business bookkeeping that records trade advances between a trader and farmers. Select **"My app doesn't provide any financial features"**, or, if Play classifies ledgers as financial, **"Other"** with: *"Bookkeeping for agricultural traders; no lending, no payments processed."* |
| **Health** | No |
| **Data deletion** | In-app: Settings → Delete my account. Web URL: https://atrivextech.com/cropyard/delete-account |

### Data safety form

| Data type | Collected | Shared | Optional? | Purpose |
|---|---|---|---|---|
| Personal info → Name | Yes | No | Required | App functionality, account management |
| Personal info → Phone number | Yes | No | Required | Account management (OTP), app functionality |
| Financial info → Other financial info | Yes | No | Required | App functionality |
| Photos and videos → Photos | Yes | No | Optional | App functionality (masked ID / court documents) |
| App activity → Other user-generated content | Yes | No | Optional | App functionality (court notes) |
| App info and performance → Crash logs | Yes | No | Required | App functionality (stability) |
| Location → Approximate | **No** | — | — | Used on device only, not collected |

- Data is encrypted in transit: **Yes**
- Users can request deletion: **Yes**
- Independent security review: No

### Permissions explained

| Permission | Why |
|---|---|
| `ACCESS_COARSE_LOCATION` | "Use my location" to list nearby mandis; never stored |
| `CAMERA` | Photo of a masked ID card / court document |
| `POST_NOTIFICATIONS` | Hearing, cheque and plan-expiry reminders |
| `INTERNET` | Sync with the server |

## Release tracks

1. **Internal testing**: you plus 2–3 staff. Run the full flow on low-end Android phones.
2. **Closed testing**: 5 pilot mandis (personal developer accounts need 12+ testers for 14 days before production. An organisation account does not).
3. **Production**, country **India**.
