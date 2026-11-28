import 'package:intl/intl.dart';

/// Business day in India Standard Time (UTC+05:30), e.g. "2026-11-28" — same as the server.
String istDayKey([DateTime? at]) {
  final t = (at ?? DateTime.now()).toUtc().add(const Duration(hours: 5, minutes: 30));
  return '${t.year.toString().padLeft(4, '0')}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';
}

String dayKeyOf(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime? parseDayKey(String? key) => key == null || key.isEmpty ? null : DateTime.tryParse(key);

/// "28 Nov 2026" in the user's language.
String formatDay(String? dayKey, String locale) {
  final d = parseDayKey(dayKey);
  if (d == null) return '—';
  try {
    return DateFormat.yMMMd(locale).format(d);
  } catch (_) {
    return DateFormat.yMMMd('en').format(d);
  }
}

String formatKg(int grams) => NumberFormat('#,##,##0.##', 'en_IN').format(grams / 1000);
