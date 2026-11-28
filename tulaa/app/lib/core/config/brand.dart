/// Brand details — final name: Tulaa (see docs/NAMING.md for the brand sheet).
/// Keep in sync with `appName` in lib/l10n/app_*.arb and functions/src/config/brand.ts.
class Brand {
  Brand._();

  static const name = 'Tulaa';
  static const tagline = 'Every kilo, every rupee — balanced.';
  static const androidApplicationId = 'com.atrivex.tulaa';
  static const company = 'Atrivex Technology Pvt Ltd';

  /// Prefix of activation codes, e.g. TULA-P12-7KQ4-X9MP. Must match the server.
  static const codePrefix = 'TULA';
  static const supportEmail = 'info@atrivextech.com';

  /// Cloud Functions region (Mumbai). Must match setGlobalOptions on the server.
  static const functionsRegion = 'asia-south1';
}
