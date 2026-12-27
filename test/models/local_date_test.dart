import 'package:flutter_test/flutter_test.dart';
import 'package:trackit/models/local_date.dart';

void main() {
  test('an entry at 11:58 pm stays on its day', () {
    final date = LocalDate.fromDateTime(DateTime(2026, 12, 26, 23, 58));
    expect(date.toString(), '2026-12-26');
  });

  test('pads month and day so text sorts like dates', () {
    expect(LocalDate(2026, 3, 7).toString(), '2026-03-07');
  });

  test('parses stored text back to the same date', () {
    expect(LocalDate.parse('2026-12-01'), LocalDate(2026, 12, 1));
  });

  test('rejects text that is not a real YYYY-MM-DD date', () {
    expect(() => LocalDate.parse('2026-02-30'), throwsFormatException);
    expect(() => LocalDate.parse('26-12-2026'), throwsFormatException);
  });

  test('compares in calendar order', () {
    expect(LocalDate(2026, 12, 31).compareTo(LocalDate(2027, 1, 1)), lessThan(0));
    expect(LocalDate(2026, 12, 1).isAfter(LocalDate(2026, 11, 30)), isTrue);
    expect(LocalDate(2026, 11, 30).isBefore(LocalDate(2026, 12, 1)), isTrue);
    expect(LocalDate(2026, 12, 1).isBefore(LocalDate(2026, 12, 1)), isFalse);
  });

  test('equal dates are equal and hash alike', () {
    expect(LocalDate(2026, 12, 1), LocalDate(2026, 12, 1));
    expect({LocalDate(2026, 12, 1), LocalDate(2026, 12, 1)}, hasLength(1));
    expect(LocalDate(2026, 12, 1), isNot(LocalDate(2026, 12, 2)));
  });

  test('addDays crosses month and year ends both ways', () {
    expect(LocalDate(2026, 12, 31).addDays(1), LocalDate(2027, 1, 1));
    expect(LocalDate(2026, 3, 1).addDays(-1), LocalDate(2026, 2, 28));
    expect(LocalDate(2028, 2, 28).addDays(1), LocalDate(2028, 2, 29));
  });

  test('toDateTime is local midnight of the same day', () {
    expect(LocalDate(2026, 12, 26).toDateTime(), DateTime(2026, 12, 26));
  });

  test("today is the device's local calendar date", () {
    final now = DateTime.now();
    expect(LocalDate.today(), LocalDate(now.year, now.month, now.day));
  });
}
