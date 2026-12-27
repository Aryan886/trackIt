import '../models/entry_kind.dart';
import '../models/site.dart';
import '../utils/names.dart';
import 'pick_list_repository.dart';

/// Reads and writes the `sites` pick list. Every entry kind points at a site.
class SitesRepository extends PickListRepository<Site> {
  SitesRepository(super.db)
      : super(
          table: 'sites',
          references: [for (final kind in EntryKind.values) (table: kind.table, column: 'site_id')],
          fromRow: Site.fromRow,
        );

  /// Adds a site at the end of the list.
  ///
  /// Throws [BlankNameException] or [DuplicateNameException].
  Future<Site> add({required String name, String? location}) => insertItem(name, {
        'location': blankToNull(location),
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });

  /// Renames a site and sets its location. Throws like [add].
  Future<void> update(String id, {required String name, String? location}) =>
      updateItem(id, name, {'location': blankToNull(location)});
}
