/// Sydney (Australia/Sydney) time, independent of the phone's own timezone.
///
/// The shop and the backend both run on Sydney time, and voucher dates from the API are
/// plain Sydney calendar days ("2026-11-30"). Comparing them with the phone's clock made a
/// voucher show "Expired" on its last valid day (and could be off by a day for anyone whose
/// phone isn't set to NSW time), so all voucher date logic goes through here.
///
/// NSW daylight saving (unchanged since 2008):
///  - AEDT (UTC+11) starts the first Sunday in October at 2:00 AEST  (= Saturday 16:00 UTC)
///  - AEST (UTC+10) resumes the first Sunday in April at 3:00 AEDT    (= Saturday 16:00 UTC)
class SydneyTime {
  SydneyTime._();

  /// Overridable clock for tests.
  static DateTime Function() clock = DateTime.now;

  /// UTC offset Sydney has at the given instant.
  static Duration offsetAt(DateTime instant) {
    final utc = instant.toUtc();
    final dstStart = _firstSundayUtcSwitch(utc.year, DateTime.october);
    final dstEnd = _firstSundayUtcSwitch(utc.year, DateTime.april);
    // Southern hemisphere: DST covers Jan..early April and early October..Dec.
    final inDst = utc.isBefore(dstEnd) || !utc.isBefore(dstStart);
    return Duration(hours: inDst ? 11 : 10);
  }

  /// Current Sydney wall-clock time (returned as a UTC-flagged DateTime holding Sydney's
  /// year/month/day/hour/minute — use its fields, not its instant).
  static DateTime now() {
    final utc = clock().toUtc();
    return utc.add(offsetAt(utc));
  }

  /// Today's date in Sydney (time part zero).
  static DateTime today() {
    final n = now();
    return DateTime.utc(n.year, n.month, n.day);
  }

  /// Parses the calendar day from an API value like "2026-11-30" or "2026-11-30 00:00:00".
  /// Returns null if there's no valid yyyy-MM-dd at the start.
  static DateTime? parseDay(Object? value) {
    final m = RegExp(r'^\s*(\d{4})-(\d{2})-(\d{2})').firstMatch((value ?? '').toString());
    if (m == null) return null;
    return DateTime.utc(int.parse(m.group(1)!), int.parse(m.group(2)!), int.parse(m.group(3)!));
  }

  /// True once [day] (a Sydney calendar day) is completely over in Sydney.
  /// A voucher expiring on the 30th is still valid all day on the 30th.
  static bool isPastDay(DateTime day) => today().isAfter(DateTime.utc(day.year, day.month, day.day));

  /// True once [day] has started in Sydney.
  static bool hasStarted(DateTime day) => !today().isBefore(DateTime.utc(day.year, day.month, day.day));

  /// The instant of the switch on the first Sunday of [month]: Saturday 16:00 UTC before it.
  static DateTime _firstSundayUtcSwitch(int year, int month) {
    var d = DateTime.utc(year, month, 1);
    while (d.weekday != DateTime.sunday) {
      d = d.add(const Duration(days: 1));
    }
    return d.subtract(const Duration(hours: 8)); // Sunday 00:00 UTC - 8h = Saturday 16:00 UTC
  }
}
