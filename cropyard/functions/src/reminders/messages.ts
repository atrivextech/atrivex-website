export type Locale = 'kn' | 'hi' | 'en' | 'ta' | 'te';
export const LOCALES: Locale[] = ['kn', 'hi', 'en', 'ta', 'te'];

/**
 * Push-notification titles in the 5 launch languages.
 * ⚠️ Have each language checked by a native speaker before release.
 */
const TEXT = {
  hearingTomorrow: {
    en: 'Court hearing tomorrow',
    kn: 'ನಾಳೆ ನ್ಯಾಯಾಲಯ ವಿಚಾರಣೆ',
    hi: 'कल अदालत में सुनवाई',
    ta: 'நாளை நீதிமன்ற விசாரணை',
    te: 'రేపు కోర్టు విచారణ',
  },
  hearingInWeek: {
    en: 'Court hearing in 7 days',
    kn: '7 ದಿನಗಳಲ್ಲಿ ನ್ಯಾಯಾಲಯ ವಿಚಾರಣೆ',
    hi: '7 दिन में अदालत में सुनवाई',
    ta: '7 நாட்களில் நீதிமன்ற விசாரணை',
    te: '7 రోజుల్లో కోర్టు విచారణ',
  },
  chequeToday: {
    en: 'Cheque date today',
    kn: 'ಇಂದು ಚೆಕ್ ದಿನಾಂಕ',
    hi: 'आज चेक की तारीख',
    ta: 'இன்று காசோலை தேதி',
    te: 'ఈరోజు చెక్ తేదీ',
  },
  planEndsInDays: {
    en: 'Your plan ends in {n} days',
    kn: 'ನಿಮ್ಮ ಪ್ಲಾನ್ {n} ದಿನಗಳಲ್ಲಿ ಮುಗಿಯುತ್ತದೆ',
    hi: 'आपका प्लान {n} दिन में खत्म होगा',
    ta: 'உங்கள் திட்டம் {n} நாட்களில் முடிவடையும்',
    te: 'మీ ప్లాన్ {n} రోజుల్లో ముగుస్తుంది',
  },
  planEndsToday: {
    en: 'Your plan ends today',
    kn: 'ನಿಮ್ಮ ಪ್ಲಾನ್ ಇಂದು ಮುಗಿಯುತ್ತದೆ',
    hi: 'आपका प्लान आज खत्म हो रहा है',
    ta: 'உங்கள் திட்டம் இன்று முடிவடைகிறது',
    te: 'మీ ప్లాన్ ఈరోజు ముగుస్తుంది',
  },
} as const satisfies Record<string, Record<Locale, string>>;

export type MessageKey = keyof typeof TEXT;

export function t(key: MessageKey, locale: string | null | undefined, vars: Record<string, string | number> = {}): string {
  const loc = (LOCALES as string[]).includes(locale ?? '') ? (locale as Locale) : 'en';
  return TEXT[key][loc].replace(/\{(\w+)\}/g, (_, k: string) => String(vars[k] ?? ''));
}
