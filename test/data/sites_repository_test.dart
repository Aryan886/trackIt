import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/data/database.dart';
import 'package:trackit/data/sites_repository.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  late Database db;
  late SitesRepository sites;
  setUp(() async {
    db = await openAppDatabase(databaseFactoryFfi, inMemoryDatabasePath);
    sites = SitesRepository(db);
  });
  tearDown(() => db.close());

  test('an added site is listed with its tidied name and location', () async {
    await sites.add(name: '  Shivaji   Nagar ', location: 'Pune');
    final all = await sites.all();
    expect(all, hasLength(1));
    expect(all.single.name, 'Shivaji Nagar');
    expect(all.single.location, 'Pune');
    expect(all.single.archived, isFalse);
  });

  test('new sites go to the end of the list', () async {
    await sites.add(name: 'B');
    await sites.add(name: 'A');
    await sites.add(name: 'C');
    expect((await sites.all()).map((s) => s.name), ['B', 'A', 'C']);
  });

  test('a duplicate name ignoring case and spaces is rejected', () async {
    await sites.add(name: 'Shivaji Nagar');
    await expectLater(sites.add(name: 'shivaji  nagar'), throwsA(isA<DuplicateNameException>()));
    expect(await sites.all(), hasLength(1));
  });

  test('an archived site still blocks its name', () async {
    final site = await sites.add(name: 'Kothrud');
    await sites.setArchived(site.id, archived: true);
    await expectLater(sites.add(name: 'KOTHRUD'), throwsA(isA<DuplicateNameException>()));
  });

  test('editing renames a site and changes its location', () async {
    final site = await sites.add(name: 'Kothrud', location: 'Pune');
    await sites.update(site.id, name: 'Kothrud Phase 2', location: '');
    final edited = (await sites.all()).single;
    expect(edited.id, site.id);
    expect(edited.name, 'Kothrud Phase 2');
    expect(edited.location, isNull);
  });

  test('a site can keep its own name with different case when edited', () async {
    final site = await sites.add(name: 'kothrud');
    await sites.update(site.id, name: 'Kothrud');
    expect((await sites.all()).single.name, 'Kothrud');
  });

  test('renaming onto another site\'s name is rejected', () async {
    await sites.add(name: 'Kothrud');
    final other = await sites.add(name: 'Baner');
    await expectLater(sites.update(other.id, name: ' kothrud'), throwsA(isA<DuplicateNameException>()));
  });

  test('archive and unarchive', () async {
    final site = await sites.add(name: 'Baner');
    await sites.setArchived(site.id, archived: true);
    expect((await sites.all()).single.archived, isTrue);
    await sites.setArchived(site.id, archived: false);
    expect((await sites.all()).single.archived, isFalse);
  });

  test('reorder saves the given order', () async {
    final a = await sites.add(name: 'A');
    final b = await sites.add(name: 'B');
    final c = await sites.add(name: 'C');
    await sites.reorder([c.id, a.id, b.id]);
    expect((await sites.all()).map((s) => s.name), ['C', 'A', 'B']);
  });

  test('an unused site can be deleted', () async {
    final site = await sites.add(name: 'Baner');
    expect(await sites.isUsed(site.id), isFalse);
    await sites.delete(site.id);
    expect(await sites.all(), isEmpty);
  });

  test('a site used by an entry cannot be deleted, only archived', () async {
    final site = await sites.add(name: 'Baner');
    await db.insert('payments', {
      'id': 'p1', 'site_id': site.id, 'log_date': '2026-12-26', 'payee_type': 'other',
      'payee_name': 'Tea stall', 'amount_paise': 5000, 'mode': 'cash',
      'created_at': 0, 'updated_at': 0,
    });
    expect(await sites.isUsed(site.id), isTrue);
    await expectLater(sites.delete(site.id), throwsA(isA<ItemInUseException>()));
    expect(await sites.all(), hasLength(1));
  });

  test('a blank name is rejected', () async {
    await expectLater(sites.add(name: '   '), throwsA(isA<BlankNameException>()));
  });
}
