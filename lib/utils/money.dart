/// Money is stored as whole paise (Rs 1,250.50 = 125050), never a double.
library;

import 'package:intl/intl.dart';

final _wholeRupees = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

/// Formats paise as rupees with Indian grouping: 12500050 -> "₹1,25,000.50".
/// Integer division keeps the value exact; only the 2-digit fraction is added back.
String formatPaise(int paise) {
  final fraction = (paise % 100).toString().padLeft(2, '0');
  return '${_wholeRupees.format(paise ~/ 100)}.$fraction';
}

final _rupees = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$');

/// Parses typed rupees ("1250", "1,250.5") into paise.
/// Returns null when the text is not a valid non-negative amount.
int? parsePaise(String text) {
  final match = _rupees.firstMatch(text.trim().replaceAll(',', ''));
  if (match == null) return null;
  final fraction = (match.group(2) ?? '').padRight(2, '0');
  return int.parse(match.group(1)!) * 100 + int.parse(fraction);
}
