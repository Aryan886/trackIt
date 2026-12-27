import 'package:sqflite/sqflite.dart';

import '../models/attachment.dart';
import '../models/date_range.dart';
import '../models/local_date.dart';
import '../models/entry_enums.dart';
import '../utils/ids.dart';
import '../utils/names.dart';
import 'attachment_repository.dart';
import 'range_query.dart';

class Bill {
  Bill.fromRow(Map<String, Object?> row)
    : id = row['id'] as String,
      siteId = row['site_id'] as String,
      logDate = LocalDate.parse(row['log_date'] as String),
      contractorId = row['contractor_id'] as String?,
      contractor = row['contractor'] as String?,
      tradeId = row['trade_id'] as String?,
      trade = row['trade'] as String?,
      number = row['bill_no'] as String?,
      billDate = row['bill_date'] == null ? null : LocalDate.parse(row['bill_date'] as String),
      amountPaise = row['amount_paise'] as int?,
      notes = row['notes'] as String?,
      source = BillSource.values.byName(row['source'] as String),
      firstPath = row['first_path'] as String?,
      pageCount = row['page_count'] as int;

  final String id;
  final String siteId;
  final LocalDate logDate;
  final String? contractorId;
  final String? contractor;
  final String? tradeId;
  final String? trade;
  final String? number;
  final LocalDate? billDate;
  final int? amountPaise;
  final String? notes;
  final BillSource source;
  final String? firstPath;
  final int pageCount;
}

class BillsRepository {
  BillsRepository(this._db);

  final Database _db;
  static const _owner = AttachmentOwner.contractorBill;

  Future<List<Bill>> forDay(String siteId, LocalDate date) =>
      _list('b.site_id = ? AND b.log_date = ?', [siteId, '$date']);

  /// Bills logged in [range], on [siteId] or every site, by log date and
  /// then the order they were saved.
  Future<List<Bill>> inRange(DateRange range, {String? siteId}) {
    final (where, args) = rangeWhere('b', range, siteId);
    return _list(where, args);
  }

  Future<List<Bill>> _list(String where, List<Object?> args) async {
    final rows = await _db.rawQuery(
      '''
      SELECT b.*, c.name AS contractor, t.name AS trade,
        (SELECT file_path FROM attachments WHERE owner_type = ? AND owner_id = b.id
          ORDER BY page_order LIMIT 1) AS first_path,
        (SELECT COUNT(*) FROM attachments WHERE owner_type = ? AND owner_id = b.id) AS page_count
      FROM contractor_bills b
      LEFT JOIN contractors c ON c.id = b.contractor_id
      LEFT JOIN trades t ON t.id = b.trade_id
      WHERE $where
      ORDER BY b.log_date, b.created_at, b.rowid
    ''',
      [_owner.type, _owner.type, ...args],
    );
    return [for (final row in rows) Bill.fromRow(row)];
  }

  Future<String> save(
    AttachmentRepository attachments, {
    required String siteId,
    required LocalDate logDate,
    required BillSource source,
    required List<String> pages,
    String? editingId,
    Set<String> removed = const {},
    String? contractorId,
    String? tradeId,
    String? number,
    LocalDate? billDate,
    int? amountPaise,
    String? notes,
  }) async {
    if (amountPaise != null && amountPaise <= 0) {
      throw ArgumentError.value(amountPaise, 'amountPaise', 'Must be positive');
    }
    final id = editingId ?? newId();
    return attachments.saveWithPhotos(_owner, '$logDate'.substring(0, 7), pages, (transaction) async {
      // Recheck inside the transaction in case another edit removed pages.
      if (pages.isEmpty) {
        final saved = await transaction.query(
          'attachments',
          columns: ['id'],
          where: 'owner_type = ? AND owner_id = ?',
          whereArgs: [_owner.type, id],
        );
        if (!saved.any((row) => !removed.contains(row['id']))) {
          throw ArgumentError('A bill needs at least one page');
        }
      }
      final now = DateTime.now().millisecondsSinceEpoch;
      final values = {
        'site_id': siteId,
        'log_date': '$logDate',
        'contractor_id': contractorId,
        'trade_id': tradeId,
        'bill_no': blankToNull(number),
        'bill_date': billDate?.toString(),
        'amount_paise': amountPaise,
        'notes': blankToNull(notes),
        'updated_at': now,
      };
      if (editingId == null) {
        await transaction.insert(_owner.table, {...values, 'id': id, 'source': source.name, 'created_at': now});
      } else {
        final changed = await transaction.update(_owner.table, values, where: 'id = ?', whereArgs: [id]);
        if (changed == 0) throw StateError('Missing bill $id');
      }
      return id;
    }, removed: removed);
  }
}
