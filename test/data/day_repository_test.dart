import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/data/database.dart';
import 'package:trackit/data/day_repository.dart';
import 'package:trackit/models/entry_kind.dart';
import 'package:trackit/models/local_date.dart';

import '../helpers/seed.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  late Database db;
  late DayRepository day;
  setUp(() async {
    db = await openAppDatabase(databaseFactoryFfi, inMemoryDatabasePath);
    day = DayRepository(db);
    await insertSite(db, 's1', 'Kothrud');
    await insertSite(db, 's2', 'Baner');
  });
  tearDown(() => db.close());

  final today = LocalDate.parse(seedDate);

  test('an empty day counts zero of every kind', () async {
    final counts = await day.counts('s1', today);
    expect({for (final kind in EntryKind.values) kind: counts[kind]},
        {for (final kind in EntryKind.values) kind: 0});
  });

  test('counts only entries for that site and date', () async {
    await insertPayment(db, 'p1', siteId: 's1');
    await insertPayment(db, 'p2', siteId: 's1');
    await insertPayment(db, 'p3', siteId: 's1', date: '2026-12-25');
    await insertPayment(db, 'p4', siteId: 's2');
    await insertLabour(db, 'l1', siteId: 's1', tradeId: 'mason');
    await insertLabour(db, 'l2', siteId: 's1', tradeId: 'helper');
    await insertWorkNote(db, 'w1', siteId: 's1');

    final counts = await day.counts('s1', today);
    expect(counts[EntryKind.payments], 2);
    expect(counts[EntryKind.labour], 2);
    expect(counts[EntryKind.workDone], 1);
    expect(counts[EntryKind.materials], 0);
    expect(counts[EntryKind.quotations], 0);
    expect(counts[EntryKind.bills], 0);
  });
}
