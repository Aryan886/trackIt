import '../models/entry_kind.dart';
import '../models/site.dart';
import '../utils/ids.dart';
import 'pick_list_repository.dart';

/// Reads and writes the `sites` pick list. Every entry kind points at a site.
class SitesRepository extends PickListRepository {
  SitesRepository(super.db)
      : super(
          table: 'sites',
          references: [for (final kind in EntryKind.values) (table: kind.table, column: 'site_id')],
        );

  /// Every site, active and archived, in the engineer's order.
  Future<List<Site>> all() async {
    final rows = await db.query(table, orderBy: 'sort_order, created_at');
    return rows.map(Site.fromRow).toList();
  }

  /// Adds a site at the end of the list.
  ///
  /// Throws [BlankNameException] or [DuplicateNameException].
  Future<Site> add({required String name, String? location}) {
    return db.transaction((txn) async {
      final row = {
        'id': newId(),
        'name': await checkName(txn, name),
        'location': _blankToNull(location),
        'archived': 0,
        'sort_order': await nextSortOrder(txn),
        'created_at': DateTime.now().millisecondsSinceEpoch,
      };
      await txn.insert(table, row);
      return Site.fromRow(row);
    });
  }

  /// Renames a site and sets its location. Entries point at the id, so the
  /// new name shows everywhere. Throws like [add].
  Future<void> update(String id, {required String name, String? location}) {
    return db.transaction((txn) async {
      await txn.update(
        table,
        {'name': await checkName(txn, name, exceptId: id), 'location': _blankToNull(location)},
        where: 'id = ?',
        whereArgs: [id],
      );
    });
  }

  static String? _blankToNull(String? text) {
    final trimmed = text?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}
