import 'package:flutter_test/flutter_test.dart';
import 'package:trackit/models/date_range.dart';
import 'package:trackit/models/local_date.dart';

void main() {
  // Saturday.
  const today = LocalDate(2026, 12, 26);

  test('today is a one-day range', () {
    final range = DateRange.preset(RangePreset.today, today);
    expect((range.start, range.end), (today, today));
  });

  test('this week runs Monday to Sunday around today', () {
    final range = DateRange.preset(RangePreset.thisWeek, today);
    expect((range.start, range.end), (const LocalDate(2026, 12, 21), const LocalDate(2026, 12, 27)));
  });

  test('this week on a Monday starts that day, on a Sunday ends that day', () {
    const monday = LocalDate(2026, 12, 21);
    const sunday = LocalDate(2026, 12, 27);
    expect(DateRange.preset(RangePreset.thisWeek, monday).start, monday);
    expect(DateRange.preset(RangePreset.thisWeek, sunday).end, sunday);
  });

  test('a week can span two years', () {
    // Thursday 31 Dec 2026.
    final range = DateRange.preset(RangePreset.thisWeek, const LocalDate(2026, 12, 31));
    expect((range.start, range.end), (const LocalDate(2026, 12, 28), const LocalDate(2027, 1, 3)));
  });

  test('this month runs from the 1st to the last day', () {
    final dec = DateRange.preset(RangePreset.thisMonth, today);
    expect((dec.start, dec.end), (const LocalDate(2026, 12, 1), const LocalDate(2026, 12, 31)));
    final feb = DateRange.preset(RangePreset.thisMonth, const LocalDate(2028, 2, 10));
    expect(feb.end, const LocalDate(2028, 2, 29));
  });

  test('both ends are inside the range', () {
    final range = DateRange(const LocalDate(2026, 12, 1), const LocalDate(2026, 12, 3));
    expect(range.contains(const LocalDate(2026, 12, 1)), isTrue);
    expect(range.contains(const LocalDate(2026, 12, 3)), isTrue);
    expect(range.contains(const LocalDate(2026, 12, 4)), isFalse);
    expect(range.contains(const LocalDate(2026, 11, 30)), isFalse);
  });

  test('a custom range given end first is put in order', () {
    final range = DateRange(const LocalDate(2026, 12, 9), const LocalDate(2026, 12, 2));
    expect((range.start, range.end), (const LocalDate(2026, 12, 2), const LocalDate(2026, 12, 9)));
  });
}
