/// Brand details — final name: CropYard (see docs/NAMING.md for the brand sheet).
/// Keep in sync with `appName` in lib/l10n/app_*.arb and functions/src/config/brand.ts.
class Brand {
  Brand._();

  static const name = 'CropYard';
  static const tagline = 'Your market yard, in your pocket.';
  static const androidApplicationId = 'com.atrivex.cropyard';
  static const company = 'Atrivex Technology Pvt Ltd';

  /// Prefix of activation codes, e.g. CYRD-P12-7KQ4-X9MP. Must match the server.
  static const codePrefix = 'CYRD';
  static const supportEmail = 'info@atrivextech.com';

  /// Cloud Functions region (Mumbai). Must match setGlobalOptions on the server.
  static const functionsRegion = 'asia-south1';
}
