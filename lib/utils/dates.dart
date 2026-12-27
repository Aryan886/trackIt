import 'package:intl/intl.dart';

import '../models/local_date.dart';

/// "Sat, 26 Dec 2026": day before month, as Indian diaries write it.
String formatDayDate(LocalDate date, String locale) =>
    DateFormat('EEE, d MMM y', locale).format(date.toDateTime());

/// "26 Dec 2026", for date ranges.
String formatShortDate(LocalDate date, String locale) =>
    DateFormat('d MMM y', locale).format(date.toDateTime());
