import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/data/database.dart';
import 'package:trackit/data/overview_repository.dart';
import 'package:trackit/models/date_range.dart';
import 'package:trackit/models/entry_kind.dart';
import 'package:trackit/models/local_date.dart';

import '../helpers/manage_helpers.dart';
import '../helpers/seed.dart';

void main() {
  setUpAll(sqfliteFfiInit);
  late Database db;
  late OverviewRepository repository;
  late String cement;
  final december = DateRange(const LocalDate(2026, 12, 1), const LocalDate(2026, 12, 31));

  setUp(() async {
    db = await openAppDatabase(databaseFactoryFfi, inMemoryDatabasePath);
    // Baner sorts before Kothrud; Old site is archived.
    await insertSite(db, 'k', 'Kothrud', sortOrder: 1);
    await insertSite(db, 'b', 'Baner', sortOrder: 0);
    await insertSite(db, 'o', 'Old site', sortOrder: 2, archived: true);
    cement = await idByName(db, 'materials', 'Cement');
    repository = OverviewRepository(db);
  });
  tearDown(() => db.close());

  test('entries group by date, newest first, then by site in sort order', () async {
    await insertMaterialLog(db, 'm1', siteId: 'k', materialId: cement, date: '2026-12-02');
    await insertMaterialLog(db, 'm2', siteId: 'k', materialId: cement, date: '2026-12-20');
    await insertMaterialLog(db, 'm3', siteId: 'b', materialId: cement, date: '2026-12-20');

    final days = await repository.load(OverviewFilter(range: december));

    expect([for (final d in days) d.date], const [LocalDate(2026, 12, 20), LocalDate(2026, 12, 2)]);
    expect([for (final s in days.first.sites) s.site.name], ['Baner', 'Kothrud']);
    expect([for (final s in days.last.sites) s.site.name], ['Kothrud']);
  });

  test('the range includes both ends and nothing outside', () async {
    await insertPayment(db, 'before', siteId: 'k', date: '2026-11-30');
    await insertPayment(db, 'first', siteId: 'k', date: '2026-12-01');
    await insertPayment(db, 'last', siteId: 'k', date: '2026-12-31');
    await insertPayment(db, 'after', siteId: 'k', date: '2027-01-01');

    final days = await repository.load(OverviewFilter(range: december));

    expect([for (final d in days) for (final s in d.sites) for (final p in s.payments) p.payment.id], ['last', 'first']);
  });

  test('every kind of entry is loaded for its site and date, in the order saved', () async {
    await insertWorkNote(db, 'w', siteId: 'k');
    await insertLabour(db, 'l1', siteId: 'k', tradeId: 'Mason', count: 4);
    await insertLabour(db, 'l2', siteId: 'k', tradeId: 'Helper', count: 6);
    await insertMaterialLog(db, 'm2', siteId: 'k', materialId: cement, createdAt: 2);
    await insertMaterialLog(db, 'm1', siteId: 'k', materialId: cement, createdAt: 1);
    await insertQuotation(db, 'q', siteId: 'k', materialId: cement);
    await insertBill(db, 'bill', siteId: 'k', amountPaise: 500000);
    await insertPayment(db, 'p', siteId: 'k');

    final site = (await repository.load(OverviewFilter(range: december))).single.sites.single;

    expect(site.date, const LocalDate(2026, 12, 26));
    expect(site.workNote?.body, 'Slab cast');
    expect({for (final l in site.labour) l.tradeName: l.count}, {'Mason': 4, 'Helper': 6});
    expect([for (final m in site.materials) m.log.id], ['m1', 'm2']);
    expect(site.materials.first.materialName, 'Cement');
    expect([for (final q in site.quotations) q.quotation.id], ['q']);
    expect([for (final b in site.bills) (b.id, b.amountPaise, b.pageCount)], [('bill', 500000, 1)]);
    expect([for (final p in site.payments) p.payeeName], ['Tea stall']);
  });

  test('one site and one kind narrow the results together', () async {
    await insertPayment(db, 'k-pay', siteId: 'k');
    await insertPayment(db, 'b-pay', siteId: 'b');
    await insertMaterialLog(db, 'k-mat', siteId: 'k', materialId: cement);

    final days = await repository.load(OverviewFilter(range: december, siteId: 'k', kind: EntryKind.payments));

    final site = days.single.sites.single;
    expect(site.site.id, 'k');
    expect([for (final p in site.payments) p.payment.id], ['k-pay']);
    expect(site.materials, isEmpty);
  });

  test('a kind filter drops dates that only hold other kinds', () async {
    await insertPayment(db, 'p', siteId: 'k', date: '2026-12-05');
    await insertWorkNote(db, 'w', siteId: 'k', date: '2026-12-06');

    final days = await repository.load(OverviewFilter(range: december, kind: EntryKind.workDone));

    expect([for (final d in days) d.date], const [LocalDate(2026, 12, 6)]);
  });

  test('archived sites still show, marked archived', () async {
    await insertPayment(db, 'p', siteId: 'o');

    final site = (await repository.load(OverviewFilter(range: december))).single.sites.single;

    expect((site.site.name, site.site.archived), ('Old site', true));
  });

  test('an empty range loads nothing', () async {
    expect(await repository.load(OverviewFilter(range: december)), isEmpty);
  });
}
