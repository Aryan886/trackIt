import 'package:sqflite/sqflite.dart';

import '../models/attachment.dart';
import '../models/building_material.dart';
import '../models/date_range.dart';
import '../models/entry_enums.dart';
import '../models/local_date.dart';
import '../models/material_log.dart';
import '../utils/ids.dart';
import '../utils/names.dart';
import 'range_query.dart';

/// The quantity is not a number above zero.
class InvalidQuantityException implements Exception {
  const InvalidQuantityException(this.quantity);
  final double quantity;
}

/// The fields of a material entry being saved.
class MaterialLogDraft {
  const MaterialLogDraft({
    required this.siteId,
    required this.date,
    required this.type,
    required this.materialId,
    required this.quantity,
    required this.unit,
    this.spec,
    this.vendorId,
    this.remarks,
  });

  final String siteId;
  final LocalDate date;
  final MaterialLogType type;
  final String materialId;
  final double quantity;
  final String unit;
  final String? spec;
  final String? vendorId;
  final String? remarks;
}

/// Reads and writes `material_logs`. Deleting goes through
/// `AttachmentRepository.deleteOwner`, so the photos go with the row.
class MaterialLogsRepository {
  MaterialLogsRepository(this._db);

  final Database _db;

  /// Saves a new entry and makes its unit the material's default. Returns
  /// its id. Throws [InvalidQuantityException].
  Future<String> add(MaterialLogDraft draft) {
    final columns = _columns(draft);
    final id = newId();
    final now = DateTime.now().millisecondsSinceEpoch;
    return _db.transaction((txn) async {
      await txn.insert('material_logs', {'id': id, ...columns, 'created_at': now, 'updated_at': now});
      await _setDefaultUnit(txn, draft.materialId, draft.unit);
      return id;
    });
  }

  /// Replaces every field of entry [id], date and site included. The
  /// material's default unit is left alone. Throws [InvalidQuantityException].
  Future<void> update(String id, MaterialLogDraft draft) async {
    await _db.update(
      'material_logs',
      {..._columns(draft), 'updated_at': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// [siteId]'s entries on [date], in the order they were saved.
  Future<List<MaterialLogEntry>> forDay(String siteId, LocalDate date) =>
      _list('l.site_id = ? AND l.log_date = ?', [siteId, '$date']);

  /// Entries dated in [range], on [siteId] or every site, by date and then
  /// the order they were saved.
  Future<List<MaterialLogEntry>> inRange(DateRange range, {String? siteId}) {
    final (where, args) = rangeWhere('l', range, siteId);
    return _list(where, args);
  }

  Future<List<MaterialLogEntry>> _list(String where, List<Object?> args) async {
    final rows = await _db.rawQuery(
      '''
      SELECT l.*, m.name AS material_name, v.name AS vendor_name,
        (SELECT COUNT(*) FROM attachments a WHERE a.owner_type = ? AND a.owner_id = l.id) AS photo_count
      FROM material_logs l
      JOIN materials m ON m.id = l.material_id
      LEFT JOIN vendors v ON v.id = l.vendor_id
      WHERE $where
      ORDER BY l.log_date, l.created_at, l.rowid
    ''',
      [AttachmentOwner.materialLog.type, ...args],
    );
    return [
      for (final row in rows)
        MaterialLogEntry(
          log: MaterialLog.fromRow(row),
          materialName: row['material_name']! as String,
          vendorName: row['vendor_name'] as String?,
          photoCount: row['photo_count']! as int,
        ),
    ];
  }

  Map<String, Object?> _columns(MaterialLogDraft draft) {
    final quantity = draft.quantity;
    if (!quantity.isFinite || quantity <= 0) throw InvalidQuantityException(quantity);
    return {
      'site_id': draft.siteId,
      'log_date': '${draft.date}',
      'type': draft.type.name,
      'material_id': draft.materialId,
      'quantity': quantity,
      'unit': draft.unit,
      'spec': blankToNull(draft.spec),
      'vendor_id': draft.type == MaterialLogType.used ? null : draft.vendorId,
      'remarks': blankToNull(draft.remarks),
    };
  }

  /// Makes [unit] the material's default, if it is one of its unit chips.
  Future<void> _setDefaultUnit(DatabaseExecutor txn, String materialId, String unit) async {
    final rows = await txn.query('materials', where: 'id = ?', whereArgs: [materialId]);
    if (rows.isEmpty || !BuildingMaterial.fromRow(rows.single).units.contains(unit)) return;
    await txn.update('materials', {'default_unit': unit}, where: 'id = ?', whereArgs: [materialId]);
  }
}
