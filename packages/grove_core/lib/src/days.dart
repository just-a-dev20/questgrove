/// Calendar helpers. A day is the user's local date as `YYYY-MM-DD`.
library;

final _dayPattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

String dayOf(DateTime t) =>
    '${t.year.toString().padLeft(4, '0')}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';

bool isValidDay(String day) =>
    _dayPattern.hasMatch(day) && dayOf(parseDay(day)) == day;

/// Midnight UTC of [day], so that differences are whole days in every zone.
DateTime parseDay(String day) => DateTime.utc(
  int.parse(day.substring(0, 4)),
  int.parse(day.substring(5, 7)),
  int.parse(day.substring(8, 10)),
);

int daysBetween(String from, String to) =>
    parseDay(to).difference(parseDay(from)).inDays;

String addDays(String day, int n) =>
    dayOf(parseDay(day).add(Duration(days: n)));

/// ISO 8601 week, for example `2026-W51`.
String weekOfDay(String day) {
  final d = parseDay(day);
  final thursday = d.add(Duration(days: 4 - d.weekday));
  final first = DateTime.utc(thursday.year);
  final week = thursday.difference(first).inDays ~/ 7 + 1;
  return '${thursday.year}-W${week.toString().padLeft(2, '0')}';
}

/// Monday of the ISO week [week].
String mondayOfWeek(String week) {
  final year = int.parse(week.substring(0, 4));
  final number = int.parse(week.substring(6));
  final jan4 = DateTime.utc(year, 1, 4);
  final firstMonday = jan4.subtract(Duration(days: jan4.weekday - 1));
  return dayOf(firstMonday.add(Duration(days: 7 * (number - 1))));
}

/// Stable 32-bit FNV-1a hash. App and server must agree on every result.
int stableHash(String text) {
  var h = 0x811c9dc5;
  for (final unit in text.codeUnits) {
    h = ((h ^ unit) * 0x01000193) & 0xffffffff;
  }
  // Final mixing: plain FNV is weak in the low bits for short, similar keys.
  h = ((h ^ (h >> 15)) * 0x2c1b3c6d) & 0xffffffff;
  h = ((h ^ (h >> 12)) * 0x297a2d39) & 0xffffffff;
  return h ^ (h >> 15);
}
