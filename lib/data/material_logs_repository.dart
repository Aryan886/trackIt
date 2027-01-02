import 'package:sqflite/sqflite.dart';

import '../models/attachment.dart';
import '../models/building_material.dart';
import '../models/date_range.dart';
import '../models/entry_enums.dart';
import '../models/local_date.dart';
import '../models/material_log.dart';
import '../utils/ids.dart';
import '../utils/names.dart';
import 'materials_repository.dart';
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
    this.addUnit = false,
    this.makeDefault = false,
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
  final bool addUnit;
  final bool makeDefault;
  final String? spec;
  final String? vendorId;
  final String? remarks;
}

/// Reads and writes `material_logs`. Deleting goes through
/// `AttachmentRepository.deleteOwner`, so the photos go with the row.
class MaterialLogsRepository {
  MaterialLogsRepository(this._db);

  final Database _db;

  Future<String> add(MaterialLogDraft draft) => _save(draft);

  Future<void> update(String id, MaterialLogDraft draft) async {
    await _save(draft, editingId: id);
  }

  Future<String> _save(MaterialLogDraft draft, {String? editingId}) {
    final columns = _columns(draft);
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = editingId ?? newId();
    return _db.transaction((transaction) async {
      if (editingId == null || draft.addUnit || draft.makeDefault) {
        columns['unit'] = await _saveUnit(transaction, draft, isNew: editingId == null);
      }
      columns['updated_at'] = now;
      if (editingId == null) {
        await transaction.insert('material_logs', {'id': id, ...columns, 'created_at': now});
      } else {
        final count = await transaction.update('material_logs', columns, where: 'id = ?', whereArgs: [id]);
        if (count != 1) throw StateError('Material log no longer exists');
      }
      return id;
    });
  }

  Future<String> _saveUnit(Transaction transaction, MaterialLogDraft draft, {required bool isNew}) async {
    final rows = await transaction.query('materials', where: 'id = ?', whereArgs: [draft.materialId]);
    if (rows.isEmpty) throw StateError('Material no longer exists');
    final material = BuildingMaterial.fromRow(rows.single);
    final unit = tidyName(draft.unit);
    final existing = material.units.where((value) => nameKey(value) == nameKey(unit)).firstOrNull;
    if (material.isBuiltin) {
      if (isNew && existing != null && existing != material.defaultUnit) {
        await transaction.update('materials', {'default_unit': existing}, where: 'id = ?', whereArgs: [material.id]);
      }
      return existing ?? unit;
    }
    // Historical entries may refer to a removed unit. Only restore it by explicit choice.
    if (draft.addUnit || draft.makeDefault) {
      final columns = materialChipColumns(draft.makeDefault ? unit : material.defaultUnit, [
        ...material.units,
        unit,
      ], material.specs);
      await transaction.update('materials', columns, where: 'id = ?', whereArgs: [material.id]);
    }
    return existing ?? unit;
  }

  /// [siteId]'s entries on [date], in the order they were saved.
  Future<List<MaterialLogEntry>> forDay(String siteId, LocalDate date) =>
      inRange(DateRange(date, date), siteId: siteId);

  /// Entries dated in [range], on [siteId] or every site, by date and then
  /// the order they were saved.
  Future<List<MaterialLogEntry>> inRange(DateRange range, {String? siteId}) async {
    final (where, args) = rangeWhere('l', range, siteId);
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
    if (draft.unit.trim().isEmpty) throw ArgumentError('A material unit is required');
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
}
