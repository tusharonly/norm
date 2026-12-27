import 'package:intl/intl.dart';

extension DateTimeExtension on DateTime {
  static final _onlydate = DateFormat('dd-MM-yyyy');

  String get onlydate => _onlydate.format(this);

  static DateTime? tryParseOnlydate(String? date) =>
      date == null ? null : _onlydate.tryParseStrict(date);

  /// Midnight, [days] calendar days away.
  ///
  /// Adding a [Duration] instead would drift when daylight saving time makes a
  /// day 23 or 25 hours long.
  DateTime addDays(int days) => DateTime(year, month, day + days);
}
