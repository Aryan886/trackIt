import 'package:flutter/services.dart';

import '../models/local_date.dart';
import '../utils/money.dart';

enum ReceiptStatus { completed, failed, pending, incoming, unclear }

class PaymentReceipt {
  const PaymentReceipt({this.amountPaise, this.date, this.upiId, required this.status});

  final int? amountPaise;
  final LocalDate? date;
  final String? upiId;
  final ReceiptStatus status;
}

Future<PaymentReceipt> readPaymentReceipt(String path) async {
  const channel = MethodChannel('trackit/receipt');
  final lines = await channel.invokeListMethod<String>('read', path);
  if (lines == null) throw const FormatException('Missing receipt text');
  return parsePaymentReceipt(lines);
}

final _amount = RegExp(
  r'^(?:(?:paid|amount|sent)\s*:?\s*)?(?:₹|rs\.?|inr)\s*'
  r'(\d+|\d{1,2}(?:,\d{2})*,\d{3}|\d{1,3}(?:,\d{3})+)(\.\d{1,2})?$',
);
final _date = RegExp(r'\b(\d{1,2})[\s/-]+([a-z]+|\d{1,2}),?[\s/-]+(20\d\d)\b');
final _upiLabel = RegExp(r'^upi\s+transaction\s+id\s*:?\s*(.*)$');
const _months = [
  'january',
  'february',
  'march',
  'april',
  'may',
  'june',
  'july',
  'august',
  'september',
  'october',
  'november',
  'december',
];

LocalDate? _readDate(RegExpMatch match) {
  final day = int.parse(match[1]!);
  final name = match[2]!;
  final month =
      int.tryParse(name) ??
      _months.indexWhere(
            (value) => value == name || value.substring(0, 3) == name || (name == 'sept' && value == 'september'),
          ) +
          1;
  final year = int.parse(match[3]!);
  final date = LocalDate(year, month, day);
  return LocalDate.fromDateTime(date.toDateTime()) == date ? date : null;
}

ReceiptStatus _readStatus(String text) {
  if (RegExp(r'\b(failed|unsuccessful|declined|cancelled|reversed|refunded|not completed)\b').hasMatch(text)) {
    return ReceiptStatus.failed;
  }
  if (RegExp(r'\b(pending|processing|in progress|initiated)\b').hasMatch(text)) return ReceiptStatus.pending;
  if (RegExp(r'\b(received from|money received|payment received|credited to)\b').hasMatch(text)) {
    return ReceiptStatus.incoming;
  }
  if (RegExp(r'\b(completed|successful|successfully)\b').hasMatch(text)) return ReceiptStatus.completed;
  return ReceiptStatus.unclear;
}

PaymentReceipt parsePaymentReceipt(List<String> lines) {
  final amounts = <int>{};
  final dates = <LocalDate>{};
  final ids = <String>{};
  final text = lines.join('\n').toLowerCase().replaceAll(RegExp(r'[ \t]+'), ' ').trim();
  final rows = text.split(RegExp(r'\s*\n\s*'));
  for (final (index, row) in rows.indexed) {
    final next = index + 1 < rows.length ? rows[index + 1] : '';
    var amount = _amount.firstMatch(row == '₹' ? row + next : row);
    // ML Kit sometimes drops ₹. Only accept a bare amount in the receipt header.
    final previous = index == 0 ? '' : rows[index - 1];
    if (amount == null &&
        RegExp(r'^(completed|successful|failed|pending|processing|paid to)\b').hasMatch(next) &&
        !RegExp(r'\b(id|ref|number|phone|account)\b').hasMatch(previous) &&
        RegExp(r'^[1-9][\d,]*(?:\.\d{1,2})?$').hasMatch(row) &&
        row.split('.').first.replaceAll(',', '').length < 10 &&
        !rows.take(index).any((line) => _upiLabel.hasMatch(line))) {
      amount = _amount.firstMatch('₹$row');
    }
    if (amount != null) {
      final value = parsePaise(amount[1]! + (amount[2] ?? ''));
      if (value != null && value > 0) amounts.add(value);
    }
    for (final match in _date.allMatches(row)) {
      final date = _readDate(match);
      if (date != null) dates.add(date);
    }
    final label = _upiLabel.firstMatch(row);
    if (label != null) {
      final value = label[1]!.isEmpty ? next : label[1]!;
      // Ignore truncated references and never guess from unrelated numbers.
      if (RegExp(r'^\d{12}$').hasMatch(value)) ids.add(value);
    }
  }
  return PaymentReceipt(
    amountPaise: amounts.singleOrNull,
    date: dates.singleOrNull,
    upiId: ids.singleOrNull,
    status: _readStatus(text),
  );
}
