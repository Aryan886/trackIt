import 'package:sqflite/sqflite.dart';

import '../models/entry_kind.dart';
import '../models/local_date.dart';

/// Reads what one date + site holds, for the day page.
class DayRepository {
  DayRepository(this._db);

  final Database _db;

  /// How many entries of each kind [siteId] has on [date]. Every kind is present.
  Future<Map<EntryKind, int>> counts(String siteId, LocalDate date) async {
    final sql = EntryKind.values
        .map((kind) => "SELECT '${kind.name}' AS kind, COUNT(*) AS n FROM ${kind.table} "
            'WHERE site_id = ? AND log_date = ?')
        .join(' UNION ALL ');
    final args = [for (final _ in EntryKind.values) ...[siteId, '$date']];
    final rows = await _db.rawQuery(sql, args);
    final byName = EntryKind.values.asNameMap();
    return {for (final row in rows) byName[row['kind']]!: row['n']! as int};
  }
}
