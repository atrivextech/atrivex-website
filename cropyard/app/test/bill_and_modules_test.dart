import 'package:cropyard/app.dart';
import 'package:cropyard/core/locale/locale_controller.dart';
import 'package:cropyard/data/models.dart';
import 'package:cropyard/features/deliveries/bill_screen.dart';
import 'package:cropyard/features/more/modules.dart';
import 'package:cropyard/l10n/generated/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Delivery _delivery() => Delivery('ABCDEF123', {
      'farmerName': 'Ramesh K',
      'farmerVillage': 'Sagar',
      'cropId': 'arecanut',
      'dayKey': '2026-11-28',
      'settlementEntryId': 'e1',
      'lines': [
        {'grade': 'rashi', 'bags': 10, 'netGrams': 700000, 'ratePerQuintalPaise': 5500000, 'amountPaise': 38500000},
      ],
      'deductions': [
        {'code': 'hamali', 'label': 'Hamali', 'amountPaise': 15000},
      ],
      'grossAmountPaise': 38500000,
      'netAmountPaise': 38485000,
      'balanceAfterPaise': -1000000,
    });

void main() {
  for (final code in supportedLanguageCodes) {
    testWidgets('settlement bill renders in $code', (tester) async {
      await tester.pumpWidget(MaterialApp(
        locale: Locale(code),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
        home: Scaffold(body: SingleChildScrollView(child: BillView(delivery: _delivery(), mandi: Mandi('m', {'name': 'Sagar Traders', 'district': 'Shivamogga'})))),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Sagar Traders'), findsOneWidget);
      expect(find.text('₹3,84,850'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('every module opens safely before the backend is connected', (tester) async {
    SharedPreferences.setMockInitialValues({'locale': 'en'});
    final locale = await LocaleController.load();
    await tester.pumpWidget(CropYardApp(locale: locale, firebaseReady: false));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.grid_view_outlined));
    await tester.pumpAndSettle();
    for (final m in AppModule.values) {
      final l = await AppLocalizations.delegate.load(const Locale('en'));
      await tester.scrollUntilVisible(find.text(m.title(l)).first, 100, scrollable: find.byType(Scrollable).last);
      await tester.tap(find.text(m.title(l)).first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: m.name);
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });
}
