import 'package:sqflite/sqflite.dart';

import '../models/local_date.dart';
import '../utils/ids.dart';

typedef UndoLabourDeletion = Future<void> Function();

class LabourRepository {
  LabourRepository(this._db);

  final Database _db;
  static const _key = 'site_id = ? AND log_date = ? AND trade_id = ?';

  Future<Map<String, int>> counts(String siteId, LocalDate date) async {
    final rows = await _db.query(
      'labour_counts',
      columns: ['trade_id', 'count'],
      where: 'site_id = ? AND log_date = ?',
      whereArgs: [siteId, '$date'],
    );
    return {for (final row in rows) row['trade_id']! as String: row['count']! as int};
  }

  /// Zero clears a trade. Omitted trades retain their history after archival.
  /// Returns an undo action only when saved rows were deleted.
  Future<UndoLabourDeletion?> save(String siteId, LocalDate date, Map<String, int> changes) {
    return _db.transaction<UndoLabourDeletion?>((transaction) async {
      final deleted = <Map<String, Object?>>[];
      final now = DateTime.now().millisecondsSinceEpoch;
      for (final MapEntry(key: tradeId, value: count) in changes.entries) {
        final key = [siteId, '$date', tradeId];
        if (count < 0) throw ArgumentError.value(count, 'count');
        if (count == 0) {
          final rows = await transaction.query('labour_counts', where: _key, whereArgs: key);
          if (rows.isEmpty) continue;
          deleted.add(rows.single);
          await transaction.delete('labour_counts', where: _key, whereArgs: key);
          continue;
        }
        final values = {'count': count, 'updated_at': now};
        final updated = await transaction.update(
          'labour_counts',
          values,
          where: _key,
          whereArgs: key,
        );
        if (updated == 0) {
          await transaction.insert('labour_counts', {
            'id': newId(),
            'site_id': siteId,
            'log_date': '$date',
            'trade_id': tradeId,
            'created_at': now,
            ...values,
          });
        }
      }
      if (deleted.isEmpty) return null;
      return () => _restore(deleted);
    });
  }

  Future<void> _restore(List<Map<String, Object?>> deleted) {
    return _db.transaction((transaction) async {
      for (final row in deleted) {
        // A newer count at the same site, date and trade takes precedence.
        await transaction.insert('labour_counts', row, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
    });
  }

  Future<void> move(
    String siteId,
    LocalDate date,
    String tradeId, {
    required String toSiteId,
    required LocalDate toDate,
  }) async {
    if (siteId == toSiteId && date == toDate) return;
    await _db.transaction((transaction) async {
      final source = [siteId, '$date', tradeId];
      final destination = [toSiteId, '$toDate', tradeId];
      final now = DateTime.now().millisecondsSinceEpoch;

      Future<int?> readCount(List<String> key) async {
        final rows = await transaction.query(
          'labour_counts',
          columns: ['count'],
          where: _key,
          whereArgs: key,
        );
        return Sqflite.firstIntValue(rows);
      }

      final count = await readCount(source);
      if (count == null) throw StateError('Labour entry no longer exists');
      final existing = await readCount(destination);
      if (existing == null) {
        await transaction.update(
          'labour_counts',
          {'site_id': toSiteId, 'log_date': '$toDate', 'updated_at': now},
          where: _key,
          whereArgs: source,
        );
        return;
      }
      final total = existing + count;
      if (total <= 0) throw StateError('Labour count overflow');
      await transaction.update(
        'labour_counts',
        {'count': total, 'updated_at': now},
        where: _key,
        whereArgs: destination,
      );
      await transaction.delete('labour_counts', where: _key, whereArgs: source);
    });
  }
}
