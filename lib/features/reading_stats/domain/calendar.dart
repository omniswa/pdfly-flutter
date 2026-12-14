/// Calendar maths on local days, stored as `yyyymmdd` integers.
///
/// Days are stepped with the [DateTime] constructor, not by adding 24 hours,
/// so daylight-saving changes cannot skip or repeat a day.
abstract final class Calendar {
  static int dayOf(DateTime time) =>
      time.year * 10000 + time.month * 100 + time.day;

  static DateTime dateOf(int day) =>
      DateTime(day ~/ 10000, day ~/ 100 % 100, day % 100);

  static int shift(int day, int days) {
    final date = dateOf(day);
    return dayOf(DateTime(date.year, date.month, date.day + days));
  }

  /// Weeks start on Monday.
  static int startOfWeek(DateTime now) =>
      shift(dayOf(now), DateTime.monday - now.weekday);

  static int startOfMonth(DateTime now) =>
      now.year * 10000 + now.month * 100 + 1;

  static int startOfYear(DateTime now) => now.year * 10000 + 101;

  static DateTime nextMidnight(DateTime now) =>
      DateTime(now.year, now.month, now.day + 1);
}
