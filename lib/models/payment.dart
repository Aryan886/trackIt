import 'entry_enums.dart';
import 'local_date.dart';
import 'payee.dart';

/// One `payments` row: money the engineer gave out on a date at a site.
class Payment {
  const Payment({
    required this.id,
    required this.siteId,
    required this.date,
    required this.payee,
    required this.amountPaise,
    required this.mode,
    this.notes,
    this.upiTransactionId,
  });

  factory Payment.fromRow(Map<String, Object?> row) => Payment(
    id: row['id']! as String,
    siteId: row['site_id']! as String,
    date: LocalDate.parse(row['log_date']! as String),
    payee: switch (row['payee_type']) {
      'contractor' => ContractorPayee(row['contractor_id']! as String),
      'vendor' => VendorPayee(row['vendor_id']! as String),
      _ => NamedPayee(row['payee_name']! as String),
    },
    amountPaise: row['amount_paise']! as int,
    mode: PaymentMode.values.asNameMap()[row['mode']] ?? PaymentMode.cash,
    upiTransactionId: row['upi_transaction_id'] as String?,
    notes: row['notes'] as String?,
  );

  final String id;
  final String siteId;
  final LocalDate date;
  final Payee payee;
  final int amountPaise;
  final PaymentMode mode;

  /// A cheque or UTR number goes here.
  final String? notes;
  final String? upiTransactionId;
}

/// A [Payment] with the payee's name as the day page shows it.
class PaymentEntry {
  const PaymentEntry({required this.payment, required this.payeeName});

  final Payment payment;
  final String payeeName;
}
