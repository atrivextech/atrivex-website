import 'package:material_ui/material_ui.dart';

/// Green of an arecanut palm, with a warm harvest accent. Large touch targets and text
/// for use at a busy mandi counter, often on low-cost phones in bright light.
class AppTheme {
  AppTheme._();

  static const seed = Color(0xFF1B7F3B);
  static const harvest = Color(0xFFE0A100);

  static ThemeData light({String? fontFamily, List<String>? fontFamilyFallback}) => _build(Brightness.light, fontFamily, fontFamilyFallback);
  static ThemeData dark() => _build(Brightness.dark, null, null);

  static ThemeData _build(Brightness brightness, String? fontFamily, List<String>? fontFamilyFallback) {
    final scheme = ColorScheme.fromSeed(seedColor: seed, secondary: harvest, brightness: brightness);
    return ThemeData(
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
      colorScheme: scheme,
      useMaterial3: true,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      appBarTheme: AppBarTheme(centerTitle: false, backgroundColor: scheme.surface),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          textStyle: TextStyle(fontFamily: fontFamily, fontFamilyFallback: fontFamilyFallback, fontSize: 17, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
    );
  }
}
