import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/data/database.dart';
import 'package:trackit/data/day_repository.dart';
import 'package:trackit/models/entry_kind.dart';
import 'package:trackit/models/local_date.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  late Database db;
  late DayRepository day;
  setUp(() async {
    db = await openAppDatabase(databaseFactoryFfi, inMemoryDatabasePath);
    day = DayRepository(db);
    for (final id in ['s1', 's2']) {
      await db.insert('sites', {'id': id, 'name': id, 'sort_order': 0, 'created_at': 0});
    }
    await db.insert('trades', {'id': 't1', 'name': 'Mason', 'is_builtin': 1, 'sort_order': 0});
    await db.insert('trades', {'id': 't2', 'name': 'Helper', 'is_builtin': 1, 'sort_order': 1});
  });
  tearDown(() => db.close());

  const today = LocalDate(2026, 12, 26);
  var nextId = 0;

  Future<void> payment(String siteId, String date) => db.insert('payments', {
        'id': 'p${nextId++}', 'site_id': siteId, 'log_date': date, 'payee_type': 'other',
        'payee_name': 'Tea stall', 'amount_paise': 100, 'mode': 'cash',
        'created_at': 0, 'updated_at': 0,
      });

  Future<void> labour(String tradeId) => db.insert('labour_counts', {
        'id': 'l${nextId++}', 'site_id': 's1', 'log_date': '$today', 'trade_id': tradeId,
        'count': 3, 'created_at': 0, 'updated_at': 0,
      });

  test('an empty day counts zero of every kind', () async {
    final counts = await day.counts('s1', today);
    expect({for (final kind in EntryKind.values) kind: counts[kind]},
        {for (final kind in EntryKind.values) kind: 0});
  });

  test('counts only entries for that site and date', () async {
    await payment('s1', '2026-12-26');
    await payment('s1', '2026-12-26');
    await payment('s1', '2026-12-25');
    await payment('s2', '2026-12-26');
    await labour('t1');
    await labour('t2');
    await db.insert('work_notes', {
      'id': 'w1', 'site_id': 's1', 'log_date': '$today', 'body': 'Slab cast',
      'created_at': 0, 'updated_at': 0,
    });

    final counts = await day.counts('s1', today);
    expect(counts[EntryKind.payments], 2);
    expect(counts[EntryKind.labour], 2);
    expect(counts[EntryKind.workDone], 1);
    expect(counts[EntryKind.materials], 0);
    expect(counts[EntryKind.quotations], 0);
    expect(counts[EntryKind.bills], 0);
  });
}
