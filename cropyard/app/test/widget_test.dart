import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cropyard/app.dart';
import 'package:cropyard/core/locale/locale_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('first launch asks for one of 5 languages, then opens home in that language', (tester) async {
    final locale = await LocaleController.load();
    await tester.pumpWidget(CropYardApp(locale: locale, firebaseReady: false));
    await tester.pumpAndSettle();

    for (final name in ['ಕನ್ನಡ', 'हिन्दी', 'English', 'தமிழ்', 'తెలుగు']) {
      expect(find.text(name), findsOneWidget);
    }

    await tester.tap(find.byKey(const ValueKey('lang-kn')));
    await tester.pumpAndSettle();

    expect(find.text('ಮುಖಪುಟ'), findsOneWidget); // "Home" in Kannada
    expect(find.text('ರೈತರು'), findsOneWidget); // "Farmers"
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('locale'), 'kn');
  });

  testWidgets('every language renders the home screen', (tester) async {
    for (final code in supportedLanguageCodes) {
      SharedPreferences.setMockInitialValues({'locale': code});
      final locale = await LocaleController.load();
      await tester.pumpWidget(CropYardApp(key: ValueKey(code), locale: locale, firebaseReady: false));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsOneWidget, reason: code);
      expect(tester.takeException(), isNull, reason: code);
    }
  });
}
