import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:trackit/models/local_date.dart';
import 'package:trackit/utils/dates.dart';

void main() {
  // The app gets locale data from flutter_localizations; a unit test loads it here.
  setUpAll(() => initializeDateFormatting('en'));

  test('day page dates read weekday, day, month, year', () {
    expect(formatDayDate(const LocalDate(2026, 12, 26), 'en'), 'Sat, 26 Dec 2026');
    expect(formatDayDate(const LocalDate(2027, 1, 4), 'en'), 'Mon, 4 Jan 2027');
  });

  test('range dates read day, month, year with no weekday', () {
    expect(formatShortDate(const LocalDate(2026, 12, 1), 'en'), '1 Dec 2026');
  });
}
