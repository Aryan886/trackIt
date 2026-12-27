import 'package:sqflite/sqflite.dart';

import '../models/pick_list_item.dart';
import '../utils/ids.dart';
import '../utils/names.dart';
import 'pick_list_errors.dart';

export 'pick_list_errors.dart';

/// A column in another table that points at a pick-list item's id.
typedef Reference = ({String table, String column});

/// The rules every pick list (sites, materials, trades, contractors,
/// vendors) shares: unique names ignoring case and spaces, archive, reorder,
/// and delete only while nothing points at the item.
///
/// Subclasses add and edit their own columns through [insertItem] and
/// [updateItem], which check the name.
abstract class PickListRepository<T extends PickListItem> {
  PickListRepository(
    this.db, {
    required this.table,
    required this.references,
    required this.fromRow,
  });

  final Database db;
  final String table;

  /// Every column that holds this list's ids. A match blocks delete.
  final List<Reference> references;

  final T Function(Map<String, Object?> row) fromRow;

  /// Every item, active and archived, in the engineer's order.
  Future<List<T>> all() async {
    final rows = await db.query(table, orderBy: 'sort_order, rowid');
    return rows.map(fromRow).toList();
  }

  /// Inserts an item named [name] with its own [columns] at the end of the
  /// list. Throws [BlankNameException] or [DuplicateNameException].
  Future<T> insertItem(String name, Map<String, Object?> columns) {
    return db.transaction((txn) async {
      final row = {
        'id': newId(),
        'name': await _checkName(txn, name),
        ...columns,
        'archived': 0,
        'sort_order': await _nextSortOrder(txn),
      };
      await txn.insert(table, row);
      return fromRow(row);
    });
  }

  /// Renames item [id] and sets its own [columns]. Entries point at the id,
  /// so the new name shows everywhere. Throws like [insertItem].
  Future<void> updateItem(String id, String name, Map<String, Object?> columns) {
    return db.transaction((txn) async {
      await txn.update(
        table,
        {'name': await _checkName(txn, name, exceptId: id), ...columns},
        where: 'id = ?',
        whereArgs: [id],
      );
    });
  }

  Future<void> setArchived(String id, {required bool archived}) async {
    await db.update(table, {'archived': archived ? 1 : 0}, where: 'id = ?', whereArgs: [id]);
  }

  /// Saves [ids] as the new order, first to last.
  Future<void> reorder(List<String> ids) async {
    final batch = db.batch();
    for (final (index, id) in ids.indexed) {
      batch.update(table, {'sort_order': index}, where: 'id = ?', whereArgs: [id]);
    }
    await batch.commit(noResult: true);
  }

  /// Whether anything points at the item.
  Future<bool> isUsed(String id) => _isUsed(db, id);

  /// Deletes an unused item. Throws [ItemInUseException] if something uses
  /// it: archive it instead.
  Future<void> delete(String id) {
    return db.transaction((txn) async {
      if (await _isUsed(txn, id)) throw ItemInUseException(id);
      await txn.delete(table, where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<bool> _isUsed(DatabaseExecutor executor, String id) async {
    final union = references
        .map((ref) => 'SELECT 1 FROM ${ref.table} WHERE ${ref.column} = ?')
        .join(' UNION ALL ');
    final rows = await executor.rawQuery('$union LIMIT 1', List.filled(references.length, id));
    return rows.isNotEmpty;
  }

  /// The tidied [name], once it is known to be non-blank and unique among
  /// every item (archived included) except [exceptId].
  Future<String> _checkName(DatabaseExecutor executor, String name, {String? exceptId}) async {
    final tidy = tidyName(name);
    if (tidy.isEmpty) throw const BlankNameException();
    final key = nameKey(tidy);
    final rows = await executor.query(table, columns: ['id', 'name']);
    if (rows.any((row) => row['id'] != exceptId && nameKey(row['name']! as String) == key)) {
      throw DuplicateNameException(tidy);
    }
    return tidy;
  }

  /// The sort order that puts a new item at the end of the list.
  Future<int> _nextSortOrder(DatabaseExecutor executor) async {
    final rows = await executor.rawQuery('SELECT COALESCE(MAX(sort_order) + 1, 0) AS n FROM $table');
    return rows.single['n']! as int;
  }
}
