/// Money is stored as whole paise (Rs 1,250.50 = 125050), never a double.
library;

import 'package:intl/intl.dart';

final _wholeRupees = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

/// Formats paise as rupees with Indian grouping: 12500050 -> "₹1,25,000.50".
/// Integer division keeps the value exact; only the 2-digit fraction is added back.
String formatPaise(int paise) {
  final abs = paise.abs();
  final fraction = (abs % 100).toString().padLeft(2, '0');
  return '${paise < 0 ? '-' : ''}${_wholeRupees.format(abs ~/ 100)}.$fraction';
}

// Up to 13 rupee digits (under Rs 10 lakh crore) keeps paise well inside int range.
final _rupees = RegExp(r'^(\d{1,13})(?:\.(\d{1,2}))?$');

/// Parses typed rupees ("1250", "1,250.5") into paise.
/// Returns null when the text is not a valid non-negative amount.
int? parsePaise(String text) {
  final match = _rupees.firstMatch(text.trim().replaceAll(',', ''));
  if (match == null) return null;
  final fraction = (match.group(2) ?? '').padRight(2, '0');
  return int.parse(match.group(1)!) * 100 + int.parse(fraction);
}

/// [paise] for an edit field: no rupee sign or grouping, and the fraction
/// only when there is one (38000 -> "380", 125050 -> "1250.50").
String editablePaise(int paise) {
  final rupees = paise ~/ 100;
  final fraction = paise % 100;
  return fraction == 0 ? '$rupees' : '$rupees.${fraction.toString().padLeft(2, '0')}';
}
