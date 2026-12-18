/// Calendar year and month without a time zone (`YYYY-MM`).
class YearMonth implements Comparable<YearMonth> {
  YearMonth(this.year, this.month) {
    RangeError.checkValueInInterval(month, 1, 12, 'month');
  }

  factory YearMonth.fromLocalDate(LocalDate date) =>
      YearMonth(date.year, date.month);

  final int year;
  final int month;

  String toIsoPrefix() =>
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}';

  YearMonth previousMonth() =>
      month == 1 ? YearMonth(year - 1, 12) : YearMonth(year, month - 1);

  YearMonth nextMonth() =>
      month == 12 ? YearMonth(year + 1, 1) : YearMonth(year, month + 1);

  @override
  int compareTo(YearMonth other) {
    final yearCmp = year.compareTo(other.year);
    return yearCmp != 0 ? yearCmp : month.compareTo(other.month);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is YearMonth && other.year == year && other.month == month);

  @override
  int get hashCode => Object.hash(year, month);

  @override
  String toString() => toIsoPrefix();
}

/// Date-only calendar value (`YYYY-MM-DD`) without any time zone offset.
class LocalDate implements Comparable<LocalDate> {
  LocalDate(this.year, this.month, this.day) {
    RangeError.checkValueInInterval(year, 1, 9999, 'year');
    RangeError.checkValueInInterval(month, 1, 12, 'month');
    final maxDay = daysInMonth(year, month);
    RangeError.checkValueInInterval(day, 1, maxDay, 'day');
  }

  /// Creates a [LocalDate] from the calendar fields of a local [DateTime].
  factory LocalDate.fromDateTime(DateTime dateTime) =>
      LocalDate(dateTime.year, dateTime.month, dateTime.day);

  /// Parses an exact `YYYY-MM-DD` string, throwing [FormatException] if invalid.
  factory LocalDate.parse(String iso) {
    final parsed = tryParse(iso);
    if (parsed == null) {
      throw FormatException('Invalid LocalDate (expected YYYY-MM-DD): $iso');
    }
    return parsed;
  }

  final int year;
  final int month;
  final int day;

  YearMonth get yearMonth => YearMonth(year, month);

  String toIsoString() =>
      '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';

  /// Returns the [LocalDate] that is [days] calendar days after (or before) this.
  LocalDate addDays(int days) {
    final utc = DateTime.utc(year, month, day + days);
    return LocalDate(utc.year, utc.month, utc.day);
  }

  static int daysInMonth(int year, int month) {
    // Day 0 of month + 1 gives the last day of `month` in UTC without DST bugs.
    return DateTime.utc(year, month + 1, 0).day;
  }

  static LocalDate? tryParse(String iso) {
    final match = _isoPattern.firstMatch(iso);
    if (match == null) return null;
    final y = int.parse(match.group(1)!);
    final m = int.parse(match.group(2)!);
    final d = int.parse(match.group(3)!);
    if (y < 1 || m < 1 || m > 12) return null;
    if (d < 1 || d > daysInMonth(y, m)) return null;
    return LocalDate(y, m, d);
  }

  static final RegExp _isoPattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  @override
  int compareTo(LocalDate other) {
    final y = year.compareTo(other.year);
    if (y != 0) return y;
    final m = month.compareTo(other.month);
    return m != 0 ? m : day.compareTo(other.day);
  }

  bool operator <(LocalDate other) => compareTo(other) < 0;
  bool operator <=(LocalDate other) => compareTo(other) <= 0;
  bool operator >(LocalDate other) => compareTo(other) > 0;
  bool operator >=(LocalDate other) => compareTo(other) >= 0;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalDate &&
          other.year == year &&
          other.month == month &&
          other.day == day);

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => toIsoString();
}

/// Optional wall-clock time (`HH:MM`, 24-hour) stored alongside [LocalDate].
class LocalTime implements Comparable<LocalTime> {
  LocalTime(this.hour, this.minute) {
    RangeError.checkValueInInterval(hour, 0, 23, 'hour');
    RangeError.checkValueInInterval(minute, 0, 59, 'minute');
  }

  factory LocalTime.parse(String hhmm) {
    final parsed = tryParse(hhmm);
    if (parsed == null) {
      throw FormatException('Invalid LocalTime (expected HH:MM): $hhmm');
    }
    return parsed;
  }

  final int hour;
  final int minute;

  String toIsoString() =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  static LocalTime? tryParse(String hhmm) {
    final match = _timePattern.firstMatch(hhmm);
    if (match == null) return null;
    final h = int.parse(match.group(1)!);
    final m = int.parse(match.group(2)!);
    if (h < 0 || h > 23 || m < 0 || m > 59) return null;
    return LocalTime(h, m);
  }

  static final RegExp _timePattern = RegExp(r'^(\d{2}):(\d{2})$');

  @override
  int compareTo(LocalTime other) {
    final h = hour.compareTo(other.hour);
    return h != 0 ? h : minute.compareTo(other.minute);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalTime && other.hour == hour && other.minute == minute);

  @override
  int get hashCode => Object.hash(hour, minute);

  @override
  String toString() => toIsoString();
}
