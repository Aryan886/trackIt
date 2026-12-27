import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/data/database.dart';
import 'package:trackit/data/labour_repository.dart';
import 'package:trackit/models/local_date.dart';

import '../helpers/seed.dart';

void main() {
  setUpAll(sqfliteFfiInit);
  late Database db;
  late LabourRepository labour;
  final today = LocalDate.parse(seedDate);
  setUp(() async {
    db = await openAppDatabase(databaseFactoryFfi, inMemoryDatabasePath);
    labour = LabourRepository(db);
    await insertSite(db, 'a', 'Baner');
    await insertSite(db, 'b', 'Kothrud');
    await insertLabour(db, 'original', siteId: 'a', tradeId: 'mason');
  });
  tearDown(() => db.close());

  test('editing updates the original row and clearing removes only that trade', () async {
    await labour.save('a', today, {'mason': 4});
    expect(await labour.counts('a', today), {'mason': 4});
    expect((await db.query('labour_counts')).single['id'], 'original');
    await insertLabour(db, 'second', siteId: 'a', tradeId: 'helper');
    final undo = await labour.save('a', today, {'mason': 0});
    expect(await labour.counts('a', today), {'helper': 3});
    await undo!();
    expect(await labour.counts('a', today), {'mason': 4, 'helper': 3});
    expect((await db.query('labour_counts', where: "trade_id = 'mason'")).single['id'], 'original');
  });

  test('undo restores cleared trades without overwriting newer counts', () async {
    await insertLabour(db, 'second', siteId: 'a', tradeId: 'helper');
    final undo = await labour.save('a', today, {'mason': 0, 'helper': 0});
    await labour.save('a', today, {'helper': 7});
    await undo!();
    expect(await labour.counts('a', today), {'mason': 3, 'helper': 7});
  });

  test('moving to an empty day preserves the count and moving in place is a no-op', () async {
    final yesterday = today.addDays(-1);
    await labour.move('a', today, 'mason', toSiteId: 'a', toDate: yesterday);
    await labour.move('a', yesterday, 'mason', toSiteId: 'a', toDate: yesterday);
    expect(await labour.counts('a', today), isEmpty);
    expect(await labour.counts('a', yesterday), {'mason': 3});
  });

  test('move adds matching trades across sites and dates only once', () async {
    final yesterday = today.addDays(-1);
    await insertLabour(db, 'other', siteId: 'a', tradeId: 'helper');
    await labour.save('b', yesterday, {'mason': 5});
    await labour.move('a', today, 'mason', toSiteId: 'b', toDate: yesterday);
    expect(await labour.counts('a', today), {'helper': 3});
    expect(await labour.counts('b', yesterday), {'mason': 8});
  });

  test('negative input rolls back the entire save', () async {
    await expectLater(labour.save('a', today, {'mason': 0, 'helper': -1}), throwsArgumentError);
    expect(await labour.counts('a', today), {'mason': 3});
  });
}
