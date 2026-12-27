/// A calendar date with no time or time zone, stored as 'YYYY-MM-DD' text.
class LocalDate implements Comparable<LocalDate> {
  const LocalDate(this.year, this.month, this.day);

  /// The device's local calendar date of [dateTime], so 11:58 pm stays on its day.
  factory LocalDate.fromDateTime(DateTime dateTime) {
    final local = dateTime.toLocal();
    return LocalDate(local.year, local.month, local.day);
  }

  factory LocalDate.today() => LocalDate.fromDateTime(DateTime.now());

  /// Parses 'YYYY-MM-DD'. Throws [FormatException] for anything else,
  /// including dates that do not exist (2026-02-30).
  factory LocalDate.parse(String text) {
    final match = _pattern.firstMatch(text);
    if (match == null) throw FormatException('Not a YYYY-MM-DD date', text);
    final date = LocalDate(int.parse(match[1]!), int.parse(match[2]!), int.parse(match[3]!));
    final check = DateTime(date.year, date.month, date.day);
    if (check.month != date.month || check.day != date.day) {
      throw FormatException('Not a real date', text);
    }
    return date;
  }

  static final _pattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  final int year;
  final int month;
  final int day;

  /// The date [days] later (or earlier, if negative).
  LocalDate addDays(int days) => LocalDate.fromDateTime(DateTime(year, month, day + days));

  /// Local midnight at the start of this date, for date pickers and formatting.
  DateTime toDateTime() => DateTime(year, month, day);

  bool isBefore(LocalDate other) => compareTo(other) < 0;
  bool isAfter(LocalDate other) => compareTo(other) > 0;

  @override
  int compareTo(LocalDate other) {
    if (year != other.year) return year - other.year;
    if (month != other.month) return month - other.month;
    return day - other.day;
  }

  @override
  bool operator ==(Object other) =>
      other is LocalDate && other.year == year && other.month == month && other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() =>
      '${year.toString().padLeft(4, '0')}-${_two(month)}-${_two(day)}';

  static String _two(int n) => n.toString().padLeft(2, '0');
}
