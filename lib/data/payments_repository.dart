import 'package:sqflite/sqflite.dart';

import '../models/date_range.dart';
import '../models/entry_enums.dart';
import '../models/local_date.dart';
import '../models/payee.dart';
import '../models/payment.dart';
import '../utils/ids.dart';
import '../utils/names.dart';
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
  });

  final String siteId;
  final LocalDate date;
  final Payee payee;
  final int amountPaise;
  final PaymentMode mode;
  final String? notes;
}

/// Reads and writes `payments`. Exactly one of `contractor_id`, `vendor_id`
/// and `payee_name` is set, the one `payee_type` names; SQLite cannot check
/// this, so every write goes through [_columns].
class PaymentsRepository {
  PaymentsRepository(this._db, {this.clock = DateTime.now});

  final Database _db;

  /// Stamps created and updated times.
  final DateTime Function() clock;

  /// Saves a new payment and returns its id. Throws
  /// [InvalidAmountException] or [PayeeRequiredException].
  Future<String> add(PaymentDraft draft) async {
    final columns = _columns(draft);
    final id = newId();
    final now = clock().millisecondsSinceEpoch;
    await _db.insert('payments', {'id': id, ...columns, 'created_at': now, 'updated_at': now});
    return id;
  }

  /// Replaces every field of payment [id], date, site and payee included.
  Future<void> update(String id, PaymentDraft draft) async {
    final columns = _columns(draft);
    await _db.update(
      'payments',
      {...columns, 'updated_at': clock().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> delete(String id) => _db.delete('payments', where: 'id = ?', whereArgs: [id]);

  /// [siteId]'s payments on [date], in the order they were saved, with each
  /// payee's current name.
  Future<List<PaymentEntry>> forDay(String siteId, LocalDate date) =>
      _list('p.site_id = ? AND p.log_date = ?', [siteId, '$date']);

  /// Payments dated in [range], on [siteId] or every site, by date and then
  /// the order they were saved.
  Future<List<PaymentEntry>> inRange(DateRange range, {String? siteId}) {
    final (where, args) = rangeWhere('p', range, siteId);
    return _list(where, args);
  }

  Future<List<PaymentEntry>> _list(String where, List<Object?> args) async {
    final rows = await _db.rawQuery(
      '''
      SELECT p.*, COALESCE(c.name, v.name, p.payee_name) AS display_name
      FROM payments p
      LEFT JOIN contractors c ON c.id = p.contractor_id
      LEFT JOIN vendors v ON v.id = p.vendor_id
      WHERE $where
      ORDER BY p.log_date, p.created_at, p.rowid''',
      args,
    );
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
      'notes': blankToNull(draft.notes),
    };
  }
}
