import 'package:sqflite/sqflite.dart';

import '../models/attachment.dart';
import '../models/date_range.dart';
import '../models/entry_enums.dart';
import '../models/local_date.dart';
import '../models/payee.dart';
import '../models/payment.dart';
import '../utils/file_types.dart';
import '../utils/ids.dart';
import '../utils/names.dart';
import 'attachment_repository.dart';
import 'range_query.dart';

/// The amount is not above zero.
class InvalidAmountException implements Exception {
  const InvalidAmountException();
}

/// A typed payee name is blank.
class PayeeRequiredException implements Exception {
  const PayeeRequiredException();
}

/// The fields of a payment being saved.
class PaymentDraft {
  const PaymentDraft({
    required this.siteId,
    required this.date,
    required this.payee,
    required this.amountPaise,
    required this.mode,
    this.notes,
    this.upiTransactionId,
  });

  final String siteId;
  final LocalDate date;
  final Payee payee;
  final int amountPaise;
  final PaymentMode mode;
  final String? notes;
  final String? upiTransactionId;
}

class DuplicatePayment implements Exception {
  const DuplicatePayment(this.id, this.site, this.date, this.payee, this.amountPaise);
  final String id;
  final String site;
  final String date;
  final String payee;
  final int amountPaise;
}

/// Reads and writes `payments`. Exactly one of `contractor_id`, `vendor_id`
/// and `payee_name` is set, the one `payee_type` names; SQLite cannot check
/// this, so every write goes through [_columns].
class PaymentsRepository {
  PaymentsRepository(this._db, {this.clock = DateTime.now});

  final Database _db;

  /// Stamps created and updated times.
  final DateTime Function() clock;

  Future<String> save(
    PaymentDraft draft, {
    String? paymentId,
    AttachmentRepository? attachments,
    String? proof,
    Set<String> removed = const {},
    Set<String> reviewed = const {},
  }) async {
    if (proof != null && attachmentFileTypeFor(proof) != AttachmentFileType.image) {
      throw ArgumentError('A payment proof must be an image');
    }
    final columns = _columns(draft);
    final id = paymentId ?? newId();
    Future<String> write(Transaction transaction) async {
      if (columns['upi_transaction_id'] case final String upi) {
        final matches = await transaction.rawQuery(
          '''
          SELECT p.id, s.name AS site, p.log_date, p.amount_paise,
                 COALESCE(c.name, v.name, p.payee_name) AS payee
          FROM payments p JOIN sites s ON s.id = p.site_id
          LEFT JOIN contractors c ON c.id = p.contractor_id
          LEFT JOIN vendors v ON v.id = p.vendor_id
          WHERE p.upi_transaction_id = ? AND p.id != ?''',
          [upi, id],
        );
        for (final row in matches) {
          final matchId = row['id'] as String;
          if (!reviewed.contains(matchId)) {
            throw DuplicatePayment(
              matchId,
              row['site'] as String,
              row['log_date'] as String,
              row['payee'] as String,
              row['amount_paise'] as int,
            );
          }
        }
      }
      if (proof != null && paymentId != null) {
        final existing = await transaction.query(
          'attachments',
          columns: ['id'],
          where: 'owner_type = ? AND owner_id = ?',
          whereArgs: [AttachmentOwner.payment.type, id],
        );
        if (existing.any((row) => !removed.contains(row['id']))) {
          throw StateError('Payment proof changed during editing');
        }
      }
      final now = clock().millisecondsSinceEpoch;
      columns['updated_at'] = now;
      if (paymentId == null) {
        await transaction.insert('payments', {'id': id, ...columns, 'created_at': now});
      } else {
        final count = await transaction.update('payments', columns, where: 'id = ?', whereArgs: [id]);
        if (count != 1) throw StateError('Payment no longer exists');
      }
      return id;
    }

    if (proof == null && removed.isEmpty) return _db.transaction(write);
    if (attachments == null) throw StateError('Payment proof storage unavailable');
    return attachments.saveWithPhotos(
      AttachmentOwner.payment,
      draft.date.toString().substring(0, 7),
      [?proof],
      write,
      removed: removed,
    );
  }

  /// Saves a new payment and returns its id. Throws
  /// [InvalidAmountException] or [PayeeRequiredException].
  Future<String> add(PaymentDraft draft) => save(draft);

  Future<void> update(String id, PaymentDraft draft) async {
    await save(draft, paymentId: id);
  }

  Future<void> delete(String id, AttachmentRepository attachments) =>
      attachments.deleteOwner(AttachmentOwner.payment, id);

  /// [siteId]'s payments on [date], in the order they were saved, with each
  /// payee's current name.
  Future<List<PaymentEntry>> forDay(String siteId, LocalDate date) => inRange(DateRange(date, date), siteId: siteId);

  /// Payments dated in [range], on [siteId] or every site, by date and then
  /// the order they were saved.
  Future<List<PaymentEntry>> inRange(DateRange range, {String? siteId}) async {
    final (where, args) = rangeWhere('p', range, siteId);
    final rows = await _db.rawQuery('''
      SELECT p.*, COALESCE(c.name, v.name, p.payee_name) AS display_name
      FROM payments p
      LEFT JOIN contractors c ON c.id = p.contractor_id
      LEFT JOIN vendors v ON v.id = p.vendor_id
      WHERE $where
      ORDER BY p.log_date, p.created_at, p.rowid''', args);
    return [
      for (final row in rows) PaymentEntry(payment: Payment.fromRow(row), payeeName: row['display_name']! as String),
    ];
  }

  /// The typed names of earlier payments on any site, latest first, each
  /// once ignoring case and spaces, for the payee search.
  Future<List<String>> typedNames() async {
    final rows = await _db.query(
      'payments',
      columns: ['payee_name'],
      where: "payee_type = 'other'",
      orderBy: 'created_at DESC, rowid DESC',
    );
    return tidyChips(rows.map((row) => row['payee_name']).whereType<String>());
  }

  static Map<String, Object?> _columns(PaymentDraft draft) {
    if (draft.amountPaise <= 0) throw const InvalidAmountException();
    final (type, contractorId, vendorId, name) = switch (draft.payee) {
      ContractorPayee(:final id) => ('contractor', id, null, null),
      VendorPayee(:final id) => ('vendor', null, id, null),
      NamedPayee(:final name) => ('other', null, null, tidyName(name)),
    };
    if (name != null && name.isEmpty) throw const PayeeRequiredException();
    return {
      'site_id': draft.siteId,
      'log_date': '${draft.date}',
      'payee_type': type,
      'contractor_id': contractorId,
      'vendor_id': vendorId,
      'payee_name': name,
      'amount_paise': draft.amountPaise,
      'mode': draft.mode.name,
      'upi_transaction_id': blankToNull(draft.upiTransactionId),
      'notes': blankToNull(draft.notes),
    };
  }
}
