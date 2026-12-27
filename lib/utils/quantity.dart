/// Material quantities: decimals allowed (2.5 brass), always above zero.
library;

import 'package:intl/intl.dart';

final _typed = RegExp(r'^(\d*)(?:\.(\d+))?$');
final _format = NumberFormat('#,##,##0.###', 'en_IN');

/// Parses a typed quantity ("50", "2.5", "1,200"). Returns null unless it
/// is a plain number above zero.
double? parseQuantity(String text) {
  final clean = text.trim().replaceAll(',', '');
  final match = _typed.firstMatch(clean);
  if (match == null || (match[1]!.isEmpty && match[2] == null)) return null;
  final value = double.parse(clean.startsWith('.') ? '0$clean' : clean);
  return value > 0 ? value : null;
}

/// [quantity] for display: Indian grouping, at most three decimals, no
/// trailing zeros (50, 2.5, 1,25,000).
String formatQuantity(double quantity) => _format.format(quantity);

/// [quantity] for an edit field: every stored decimal and no grouping, so
/// saving an untouched field never rounds the entry.
String editableQuantity(double quantity) =>
    quantity == quantity.truncateToDouble() ? '${quantity.toInt()}' : '$quantity';
