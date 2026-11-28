import 'package:intl/intl.dart';

/// Indian grouping: ₹1,23,456 (or ₹1,23,456.50 with [showPaise]).
/// Money is always carried as integer paise; this is for display only.
String formatPaise(int paise, {bool showPaise = false}) {
  final f = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: showPaise ? 2 : 0);
  return f.format(paise / 100);
}

/// "₹55,969 / qtl" style rate.
String formatRatePerQuintal(int paise) => formatPaise(paise);

/// Parses what a user types ("1,50,000", "1500.50") into paise. Returns null if invalid.
int? parseRupeesToPaise(String input) {
  final cleaned = input.replaceAll(',', '').replaceAll('₹', '').trim();
  if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(cleaned)) return null;
  final parts = cleaned.split('.');
  final rupees = int.parse(parts[0]);
  final paise = parts.length > 1 ? int.parse(parts[1].padRight(2, '0')) : 0;
  return rupees * 100 + paise;
}
