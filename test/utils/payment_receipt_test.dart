import 'package:flutter_test/flutter_test.dart';
import 'package:trackit/models/local_date.dart';
import 'package:trackit/services/payment_receipt.dart';
import 'package:trackit/utils/money.dart';

void main() {
  test('Indian currency and a labeled UPI ID round trip without losing zeros', () {
    final receipt = parsePaymentReceipt([
      '₹1,23,456.70',
      'Completed',
      '26 December 2026, 10:40 am',
      'UPI transaction ID',
      '001234567890',
      'Google transaction ID',
      '123456789123',
    ]);
    expect(receipt.amountPaise, 12345670);
    expect(formatPaise(receipt.amountPaise!), '₹1,23,456.70');
    expect(receipt.date, const LocalDate(2026, 12, 26));
    expect(receipt.upiId, '001234567890');
    expect(receipt.status, ReceiptStatus.completed);
  });

  test('offline ML Kit can omit the rupee sign in the amount above Completed', () {
    final receipt = parsePaymentReceipt([
      'Paid to Test Contractor',
      '1,23,456.70',
      'Completed',
      '26 Dec 2026, 10:40 am',
      'UPI transaction ID',
      '001234567890',
      'Google transaction ID',
      'ABC123EXAMPLE',
    ]);
    expect(receipt.amountPaise, 12345670);
    expect(receipt.upiId, '001234567890');
    expect(parsePaymentReceipt(['Paid to A', '500', 'Completed']).amountPaise, 50000);
  });

  test('shared GPay receipts show the amount above Paid to', () {
    for (final (amount, paise) in [('150', 15000), ('1,000', 100000)]) {
      final receipt = parsePaymentReceipt([
        amount,
        'Paid to',
        'Test Recipient',
        '4 December 2026, 5:15 pm',
        'POWERED BY',
        'UPI',
      ]);
      expect(receipt.amountPaise, paise);
      expect(receipt.date, const LocalDate(2026, 12, 4));
      expect(receipt.upiId, isNull);
      expect(receipt.status, ReceiptStatus.unclear);
    }
  });

  test('unlabeled references and phone numbers are not amounts', () {
    for (final lines in [
      ['9876543210', 'Completed'],
      ['9876543210', 'Paid to'],
      ['UPI transaction ID', '123456', 'Paid to'],
      ['1,00', 'Paid to'],
      ['150', 'Paid today'],
      ['UPI transaction ID', '123456', 'Completed'],
      ['Google transaction ID', '987654', 'Completed'],
      ['987654', 'More details'],
    ]) {
      expect(parsePaymentReceipt(lines).amountPaise, isNull);
    }
  });

  test('ambiguous amounts, impossible dates and cropped IDs stay empty', () {
    final receipt = parsePaymentReceipt(['₹40', '₹50', '31 Feb 2026', 'UPI transaction ID: 1234', 'name@upi']);
    expect(receipt.amountPaise, isNull);
    expect(receipt.date, isNull);
    expect(receipt.upiId, isNull);
    expect(receipt.status, ReceiptStatus.unclear);
  });

  test('failed, pending and incoming labels take precedence over completed', () {
    for (final (text, status) in [
      ('Failed', ReceiptStatus.failed),
      ('Pending', ReceiptStatus.pending),
      ('Received from', ReceiptStatus.incoming),
    ]) {
      final receipt = parsePaymentReceipt(['₹', '1,250.50', 'Completed', text, '26 Dec, 2026']);
      expect(receipt.amountPaise, 125050);
      expect(receipt.status, status);
      expect(receipt.date, const LocalDate(2026, 12, 26));
    }
  });
}
