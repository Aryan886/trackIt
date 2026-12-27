import 'local_date.dart';

/// The Overview's date range choices (SPEC Screens 9).
enum RangePreset { today, thisWeek, thisMonth, custom }

/// Calendar dates from [start] to [end], both included.
class DateRange {
  /// Puts the two dates in order, so a custom range picked end first still works.
  factory DateRange(LocalDate a, LocalDate b) => a.isAfter(b) ? DateRange._(b, a) : DateRange._(a, b);

  const DateRange._(this.start, this.end);

  /// The whole calendar period [preset] names around [today]: a week runs
  /// Monday to Sunday. [RangePreset.custom] has no period of its own and
  /// gives today.
  factory DateRange.preset(RangePreset preset, LocalDate today) {
    switch (preset) {
      case RangePreset.today || RangePreset.custom:
        return DateRange._(today, today);
      case RangePreset.thisWeek:
        final monday = today.addDays(1 - today.toDateTime().weekday);
        return DateRange._(monday, monday.addDays(6));
      case RangePreset.thisMonth:
        // Day 0 of next month is this month's last day.
        final last = DateTime(today.year, today.month + 1, 0);
        return DateRange._(LocalDate(today.year, today.month, 1), LocalDate.fromDateTime(last));
    }
  }

  final LocalDate start;
  final LocalDate end;

  bool contains(LocalDate date) => !date.isBefore(start) && !date.isAfter(end);

  @override
  bool operator ==(Object other) => other is DateRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);
}
