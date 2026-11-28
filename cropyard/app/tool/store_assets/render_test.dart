// Renders CropYard's store screenshots from the real app screens, fed with sample data through a fake
// Firestore (no backend needed):
//   - App Store 6.9" (1320×2868)  → ios/fastlane/screenshots/en-GB/iphone69_N.png
//   - Google Play phone (1080×1920) → android/fastlane/metadata/android/en-IN/images/phoneScreenshots/N.png
//
// Run:  flutter test tool/store_assets/render_test.dart
// Fonts: Roboto/Material icons from the Flutter SDK cache; Inter + Noto (OFL) from tool/store_assets/fonts.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cropyard/core/format/dates.dart';
import 'package:cropyard/core/locale/locale_controller.dart';
import 'package:cropyard/core/scope/app_scope.dart';
import 'package:cropyard/core/session/session.dart';
import 'package:cropyard/core/theme/app_theme.dart';
import 'package:cropyard/data/models.dart';
import 'package:cropyard/data/repo.dart';
import 'package:cropyard/features/dashboard/dashboard_screen.dart';
import 'package:cropyard/features/deliveries/bill_screen.dart';
import 'package:cropyard/features/farmers/farmers_screen.dart';
import 'package:cropyard/features/market_rates/market_rates_screen.dart';
import 'package:cropyard/features/more/module_screen.dart';
import 'package:cropyard/features/more/modules.dart';
import 'package:cropyard/l10n/generated/app_localizations.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _iosDir = 'ios/fastlane/screenshots/en-GB';
const _playDir = 'android/fastlane/metadata/android/en-IN/images/phoneScreenshots';
const _green = Color(0xFF1B7F3B);
const _greenDark = Color(0xFF0F5A28);
const _fallback = ['NotoSansKannada', 'NotoSansDevanagari', 'NotoSansTamil', 'NotoSansTelugu'];

final _shotKey = GlobalKey();

class _Shot {
  const _Shot(this.caption, this.locale, this.screen);
  final String caption;
  final String locale;
  final Widget screen;
}

final _shots = <_Shot>[
  const _Shot('Every farmer\'s khata,\nalways balanced', 'en', DashboardScreen()),
  const _Shot('All farmers and balances\nin one place', 'en', FarmersScreen()),
  const _Shot('Crop bills by grade,\nshared on WhatsApp', 'en', BillScreen(deliveryId: 'd1')),
  const _Shot('Court dates and cheques,\nnever missed', 'en', ModuleScreen(module: AppModule.courtCases)),
  const _Shot('Market rates\nnear you', 'en', MarketRatesScreen()),
  const _Shot('ಕನ್ನಡ · हिन्दी · English\nதமிழ் · తెలుగు', 'kn', BillScreen(deliveryId: 'd1')),
];

void main() {
  setUpAll(_loadFonts);

  testWidgets('App Store 6.9" screenshots', (tester) async {
    await _render(tester, px: const Size(1320, 2868), dpr: 3, dir: _iosDir, name: (i) => 'iphone69_$i.png');
  });

  testWidgets('Google Play phone screenshots', (tester) async {
    await _render(tester, px: const Size(1080, 1920), dpr: 2.6, dir: _playDir, name: (i) => '$i.png');
  });
}

Future<void> _render(WidgetTester tester, {required Size px, required double dpr, required String dir, required String Function(int) name}) async {
  tester.view.physicalSize = px;
  tester.view.devicePixelRatio = dpr;
  addTearDown(tester.view.reset);
  FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTouch;
  debugDisableShadows = false;

  final db = FakeFirebaseFirestore();
  await _seed(db);
  Repo.debugDb = db;
  final mandi = Mandi('demo', (await db.doc('mandis/demo').get()).data()!);
  final session = Session(firebaseReady: true)..debugSignIn(uid: 'owner', mandi: mandi, member: Member('owner', {'role': 'owner'}));

  final logical = px / dpr;
  final captionH = logical.height * 0.2;
  final appSize = Size(logical.width * 0.86, logical.height - captionH - 24);

  for (var i = 0; i < _shots.length; i++) {
    final shot = _shots[i];
    final locale = LocaleController(Locale(shot.locale));
    final theme = AppTheme.light(fontFamily: 'Roboto', fontFamilyFallback: _fallback);
    await tester.pumpWidget(RepaintBoundary(
      key: _shotKey,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: DecoratedBox(
          decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [_green, _greenDark])),
          child: Column(children: [
            SizedBox(
              height: captionH,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(shot.caption,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontFamily: 'Inter', fontFamilyFallback: _fallback, fontWeight: FontWeight.w800, fontSize: logical.width * 0.075, height: 1.2, color: Colors.white)),
                ),
              ),
            ),
            Container(
              width: appSize.width,
              height: appSize.height,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(28), border: Border.all(color: Colors.black, width: 6)),
              child: MediaQuery(
                data: MediaQueryData(size: appSize, devicePixelRatio: dpr, padding: const EdgeInsets.only(top: 20)),
                child: AppScope(
                  locale: locale,
                  session: session,
                  child: MaterialApp(
                    debugShowCheckedModeBanner: false,
                    theme: theme,
                    locale: Locale(shot.locale),
                    supportedLocales: AppLocalizations.supportedLocales,
                    localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
                    home: shot.screen,
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    final ctx = tester.element(find.byType(Scaffold).first);
    await tester.runAsync(() => precacheImage(const AssetImage('assets/branding/icon.png'), ctx));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      final boundary = _shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: dpr);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$dir/${name(i + 1)}')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }
  Repo.debugDb = null;
  debugDisableShadows = true;
}

Future<void> _seed(FakeFirebaseFirestore db) async {
  final today = istDayKey();
  String inDays(int d) => istDayKey(DateTime.now().add(Duration(days: d)));
  final m = db.doc('mandis/demo');
  await m.set({
    'name': 'Sri Ganesh Traders',
    'village': 'Sagar',
    'district': 'Shivamogga',
    'state': 'Karnataka',
    'gstin': '29ABCDE1234F1Z5',
    'crops': ['arecanut'],
    'subscription': {'plan': 'premium', 'validUntil': DateTime.now().add(const Duration(days: 300)).millisecondsSinceEpoch},
    'counts': {'activeFarmers': 8, 'staff': 2, 'courtCases': 3},
    'settings': {
      'deductions': [
        {'code': 'hamali', 'label': 'Hamali', 'type': 'perBag', 'valuePaise': 1500},
        {'code': 'commission', 'label': 'Commission', 'type': 'percent', 'valueBps': 150},
      ],
    },
  });
  await m.collection('members').doc('owner').set({'role': 'owner'});
  const farmers = [
    ('f1', 'Ramesh Hegde', 'Sagar', 248000000),
    ('f2', 'Manjunath Gowda', 'Sorab', 165050000),
    ('f3', 'Lakshmi Bai', 'Anandapura', 92000000),
    ('f4', 'Prakash Bhat', 'Thirthahalli', 78500000),
    ('f5', 'Nagaraj K', 'Hosanagara', 51000000),
    ('f6', 'Sumitra Devi', 'Sagar', 23000000),
    ('f7', 'Basavaraj Patil', 'Shikaripura', -1200000),
    ('f8', 'Shivappa N', 'Sorab', 0),
  ];
  for (final f in farmers) {
    await m.collection('farmers').doc(f.$1).set({'name': f.$2, 'village': f.$3, 'phone': '+9198450${f.$1.substring(1).padLeft(5, '0')}', 'balancePaise': f.$4, 'status': 'active'});
  }
  for (final (i, amt) in [(1, 5000000), (2, 2500000), (3, 1200000)].indexed.map((e) => e.$2)) {
    await m.collection('ledger').doc('e$i').set({'farmerId': 'f$i', 'type': 'ADVANCE', 'direction': 'debit', 'amountPaise': amt, 'mode': 'cash', 'dayKey': today, 'balanceAfterPaise': amt, 'ack': {'status': 'confirmed'}});
  }
  final cases = [
    ('Ramesh Hegde', 'JMFC Court, Sagar', 'CC 412/2026', 2),
    ('Manjunath Gowda', 'Civil Judge, Sorab', 'OS 88/2026', 5),
    ('Nagaraj K', 'JMFC Court, Shivamogga', 'CC 1290/2025', 19),
  ];
  for (var i = 0; i < cases.length; i++) {
    final c = cases[i];
    await m.collection('courtCases').doc('c$i').set({'farmerName': c.$1, 'court': c.$2, 'caseNumber': c.$3, 'nextHearingDate': inDays(c.$4), 'status': 'open', 'createdAt': DateTime.now()});
  }
  await m.collection('cheques').doc('q1').set({'farmerName': 'Lakshmi Bai', 'number': '004512', 'bank': 'SBI', 'amountPaise': 50000000, 'date': inDays(3), 'status': 'pending', 'createdAt': DateTime.now()});
  await m.collection('deliveries').doc('d1').set({
    'farmerId': 'f1',
    'farmerName': 'Ramesh Hegde',
    'farmerVillage': 'Sagar',
    'cropId': 'arecanut',
    'dayKey': today,
    'settledDayKey': today,
    'settlementEntryId': 'e9',
    'lines': [
      {'grade': 'rashi', 'bags': 10, 'netGrams': 700000, 'ratePerQuintalPaise': 5560000, 'amountPaise': 38920000},
      {'grade': 'chali_new', 'bags': 2, 'netGrams': 139000, 'ratePerQuintalPaise': 4650000, 'amountPaise': 6463500},
    ],
    'deductions': [
      {'code': 'hamali', 'label': 'Hamali', 'amountPaise': 18000},
      {'code': 'commission', 'label': 'Commission', 'amountPaise': 680753},
    ],
    'totalBags': 12,
    'totalNetGrams': 839000,
    'grossAmountPaise': 45383500,
    'totalDeductionsPaise': 698753,
    'netAmountPaise': 44684747,
    'balanceAfterPaise': 203315253,
  });
  final markets = [
    ('karnataka__shimoga__sagar', 'Sagar', 'Shivamogga', 14.1667, 75.0333),
    ('karnataka__shimoga__shimoga', 'Shivamogga', 'Shivamogga', 13.9299, 75.5681),
    ('karnataka__uttar-kannad__sirsi', 'Sirsi', 'Uttara Kannada', 14.6195, 74.8354),
    ('karnataka__shimoga__thirthahalli', 'Thirthahalli', 'Shivamogga', 13.6889, 75.2433),
    ('karnataka__davangere__channagiri', 'Channagiri', 'Davanagere', 14.0247, 75.926),
    ('karnataka__dakshin-kannad__puttur', 'Puttur', 'Dakshina Kannada', 12.7593, 75.2016),
  ];
  for (final mk in markets) {
    await db.doc('markets/${mk.$1}').set({'name': mk.$2, 'district': mk.$3, 'state': 'Karnataka', 'lat': mk.$4, 'lng': mk.$5});
  }
}

Future<void> _loadFonts() async {
  var dir = File(Platform.resolvedExecutable).parent;
  Directory? sdkFonts;
  for (var i = 0; i < 8 && sdkFonts == null; i++) {
    final candidate = Directory('${dir.path}/bin/cache/artifacts/material_fonts');
    if (candidate.existsSync()) sdkFonts = candidate;
    dir = dir.parent;
  }
  sdkFonts ??= Directory('${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts');
  ByteData read(String path) => ByteData.sublistView(File(path).readAsBytesSync());
  Future<void> family(String name, List<String> paths) async {
    final loader = FontLoader(name);
    for (final p in paths) {
      loader.addFont(Future.value(read(p)));
    }
    await loader.load();
  }

  final s = sdkFonts.path;
  await family('Roboto', ['$s/Roboto-Regular.ttf', '$s/Roboto-Medium.ttf', '$s/Roboto-Bold.ttf', '$s/Roboto-Black.ttf']);
  await family('MaterialIcons', ['$s/MaterialIcons-Regular.otf']);
  const f = 'tool/store_assets/fonts';
  await family('Inter', ['$f/Inter-ExtraBold.otf', '$f/Inter-SemiBold.otf']);
  for (final n in _fallback) {
    await family(n, ['$f/$n.ttf']);
  }
}
