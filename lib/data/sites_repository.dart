import 'package:sqflite/sqflite.dart';

import '../models/site.dart';
import '../utils/ids.dart';
import '../utils/names.dart';
import 'pick_list_errors.dart';

export 'pick_list_errors.dart';

/// Reads and writes the `sites` pick list.
class SitesRepository {
  SitesRepository(this._db);

  final Database _db;

  /// Every site, active and archived, in the engineer's order.
  Future<List<Site>> all() async {
    final rows = await _db.query('sites', orderBy: 'sort_order, created_at');
    return rows.map(Site.fromRow).toList();
  }

  /// Adds a site at the end of the list.
  ///
  /// Throws [BlankNameException] or [DuplicateNameException].
  Future<Site> add({required String name, String? location}) {
    return _db.transaction((txn) async {
      final tidy = await _checkName(txn, name);
      final next = Sqflite.firstIntValue(
        await txn.rawQuery('SELECT COALESCE(MAX(sort_order) + 1, 0) FROM sites'),
      )!;
      final row = {
        'id': newId(),
        'name': tidy,
        'location': _blankToNull(location),
        'archived': 0,
        'sort_order': next,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      };
      await txn.insert('sites', row);
      return Site.fromRow(row);
    });
  }

  /// Renames a site and sets its location. Entries point at the id, so the
  /// new name shows everywhere. Throws like [add].
  Future<void> update(String id, {required String name, String? location}) {
    return _db.transaction((txn) async {
      final tidy = await _checkName(txn, name, exceptId: id);
      await txn.update(
        'sites',
        {'name': tidy, 'location': _blankToNull(location)},
        where: 'id = ?',
        whereArgs: [id],
      );
    });
  }

  Future<void> setArchived(String id, {required bool archived}) async {
    await _db.update('sites', {'archived': archived ? 1 : 0}, where: 'id = ?', whereArgs: [id]);
  }

  /// Saves [ids] as the new order, first to last.
  Future<void> reorder(List<String> ids) async {
    final batch = _db.batch();
    for (final (index, id) in ids.indexed) {
      batch.update('sites', {'sort_order': index}, where: 'id = ?', whereArgs: [id]);
    }
    await batch.commit(noResult: true);
  }

  /// Whether any entry points at the site.
  Future<bool> isUsed(String id) => _isUsed(_db, id);

  /// Deletes an unused site. Throws [ItemInUseException] if an entry uses
  /// it: archive it instead.
  Future<void> delete(String id) {
    return _db.transaction((txn) async {
      if (await _isUsed(txn, id)) throw ItemInUseException(id);
      await txn.delete('sites', where: 'id = ?', whereArgs: [id]);
    });
  }

  /// Every entry table has a `site_id`.
  static const _entryTables = [
    'material_logs', 'labour_counts', 'work_notes',
    'quotations', 'contractor_bills', 'payments',
  ];

  static Future<bool> _isUsed(DatabaseExecutor db, String id) async {
    final union = _entryTables
        .map((table) => 'SELECT 1 FROM $table WHERE site_id = ?')
        .join(' UNION ALL ');
    final rows = await db.rawQuery('$union LIMIT 1', List.filled(_entryTables.length, id));
    return rows.isNotEmpty;
  }

  /// The tidied [name], once it is known to be non-blank and unique
  /// among every site (archived included) except [exceptId].
  Future<String> _checkName(DatabaseExecutor db, String name, {String? exceptId}) async {
    final tidy = tidyName(name);
    if (tidy.isEmpty) throw const BlankNameException();
    final rows = await db.query('sites', columns: ['id', 'name']);
    final key = nameKey(tidy);
    for (final row in rows) {
      if (row['id'] != exceptId && nameKey(row['name']! as String) == key) {
        throw DuplicateNameException(tidy);
      }
    }
    return tidy;
  }

  static String? _blankToNull(String? text) {
    final trimmed = text?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}
