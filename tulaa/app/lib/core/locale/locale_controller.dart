import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The five launch languages, in the order shown on the language screen.
const supportedLanguageCodes = ['kn', 'hi', 'en', 'ta', 'te'];

/// Each language written in its own script, so anyone can find theirs.
const nativeLanguageNames = <String, String>{
  'kn': 'ಕನ್ನಡ',
  'hi': 'हिन्दी',
  'en': 'English',
  'ta': 'தமிழ்',
  'te': 'తెలుగు',
};

/// Holds the chosen language (null until the user picks one on first launch).
class LocaleController extends ValueNotifier<Locale?> {
  LocaleController(super.value);

  static const _key = 'locale';

  static Future<LocaleController> load() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString(_key);
    return LocaleController(supportedLanguageCodes.contains(code) ? Locale(code!) : null);
  }

  Future<void> choose(String languageCode) async {
    if (!supportedLanguageCodes.contains(languageCode)) return;
    value = Locale(languageCode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, languageCode);
  }
}
