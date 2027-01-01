import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/data/database.dart';
import 'package:trackit/data/schema.dart';

/// Table and index names exactly as SPEC.md "Data model" lists them.
const expectedTables = {
  'sites', 'materials', 'trades', 'work_categories', 'contractors', 'vendors',
  'material_logs', 'labour_counts', 'work_notes', 'quotations',
  'contractor_bills', 'payments', 'attachments',
};
const expectedIndexes = {
  'idx_material_logs_site_date', 'idx_labour_site_date',
  'idx_quotations_site_date', 'idx_quotations_pending',
  'idx_payments_upi', 'idx_bills_site_date', 'idx_payments_site_date', 'idx_attachments_owner',
};

Map<String, Object> site(String id) => {'id': id, 'name': 'A', 'sort_order': 0, 'created_at': 0};

Map<String, Object> workNote(String id, {String siteId = 's1'}) => {
      'id': id, 'site_id': siteId, 'log_date': '2026-12-26', 'body': 'x',
      'created_at': 0, 'updated_at': 0,
    };

Future<Set<String>> namesOf(Database db, String type) async {
  final rows = await db.query(
    'sqlite_master',
    columns: ['name'],
    where: "type = ? AND name NOT LIKE 'sqlite_%'",
    whereArgs: [type],
  );
  return {for (final row in rows) row['name']! as String};
}

void main() {
  setUpAll(sqfliteFfiInit);

  late Database db;
  setUp(() async => db = await openAppDatabase(databaseFactoryFfi, inMemoryDatabasePath));
  tearDown(() => db.close());

  test('creates the tables from SPEC', () async {
    expect(await namesOf(db, 'table'), expectedTables);
  });

  test('creates the indexes from SPEC', () async {
    expect(await namesOf(db, 'index'), expectedIndexes);
  });

  test('enforces one work note per site and day', () async {
    await db.insert('sites', site('s1'));
    await db.insert('work_notes', workNote('n1'));
    expect(() => db.insert('work_notes', workNote('n2')), throwsA(isA<DatabaseException>()));
  });

  test('enforces foreign keys', () async {
    expect(
      () => db.insert('work_notes', workNote('n1', siteId: 'missing')),
      throwsA(isA<DatabaseException>()),
    );
  });

  test('upgrading v1 preserves people, notes and user choices', () async {
    final path = p.join(await databaseFactoryFfi.getDatabasesPath(), 'migration_test.db');
    await databaseFactoryFfi.deleteDatabase(path);
    addTearDown(() => databaseFactoryFfi.deleteDatabase(path));

    final original = await openAppDatabase(databaseFactoryFfi, path);
    await original.insert('sites', site('s1'));
    await original.insert('work_notes', workNote('n1'));
    await original.delete('trades');
    await original.execute('DROP TABLE payments');
    await original.execute(legacyPayments);
    await original.execute('CREATE INDEX idx_payments_site_date ON payments(site_id, log_date)');
    await original.execute('DROP TABLE quotations');
    await original.execute('DROP TABLE work_categories');
    await original.execute(legacyQuotations);
    for (final table in ['contractors', 'vendors']) {
      await original.execute('ALTER TABLE $table DROP COLUMN sort_order');
      await original.insert(table, {'id': 'a', 'name': 'Anil'});
      await original.insert(table, {'id': 'b', 'name': 'Ravi', 'archived': 1});
    }
    await original.insert('quotations', {
      'id': 'quote', 'site_id': 's1', 'log_date': '2026-12-26',
      'material_id': (await original.query('materials')).first['id'],
      'quantity': 2, 'unit': 'bags', 'rate_paise': 300,
      'created_at': 0, 'updated_at': 0,
    });
    await original.setVersion(1);
    await original.close();

    final upgraded = await openAppDatabase(databaseFactoryFfi, path);
    addTearDown(upgraded.close);
    expect(await upgraded.getVersion(), schemaVersion);
    expect((await upgraded.query('work_notes')).single['body'], 'x');
    expect(await upgraded.query('trades'), isEmpty);
    final quote = (await upgraded.query('quotations')).single;
    expect(quote['pricing_method'], 'unit');
    expect(quote['rate_paise'], 300);
    expect(await upgraded.query('work_categories'), hasLength(7));
    for (final table in ['contractors', 'vendors']) {
      final people = await upgraded.query(table, orderBy: 'sort_order');
      expect(people.map((person) => person['sort_order']), [0, 1]);
      expect(people.last['archived'], 1);
    }
    expect(await namesOf(upgraded, 'index'), expectedIndexes);
  });

  test('v3 upgrade preserves the payment and its site index', () async {
    final path = p.join(await databaseFactoryFfi.getDatabasesPath(), 'payment_migration_test.db');
    await databaseFactoryFfi.deleteDatabase(path);
    addTearDown(() => databaseFactoryFfi.deleteDatabase(path));
    final old = await openAppDatabase(databaseFactoryFfi, path);
    await old.insert('sites', site('s1'));
    await old.execute('DROP INDEX idx_payments_upi');
    await old.execute('ALTER TABLE payments DROP COLUMN upi_transaction_id');
    await old.insert('payments', {
      'id': 'p', 'site_id': 's1', 'log_date': '2026-12-26', 'payee_type': 'other', 'payee_name': 'Tea',
      'mode': 'upi', 'amount_paise': 125050, 'created_at': 0, 'updated_at': 0,
    });
    await old.setVersion(3);
    await old.close();
    final upgraded = await openAppDatabase(databaseFactoryFfi, path);
    addTearDown(upgraded.close);
    final payment = (await upgraded.query('payments')).single;
    expect(payment, containsPair('upi_transaction_id', null));
    expect(payment['amount_paise'], 125050);
    expect(await namesOf(upgraded, 'index'), expectedIndexes);
  });

  test('opening a newer diary fails without changing it', () async {
    final path = p.join(await databaseFactoryFfi.getDatabasesPath(), 'newer_test.db');
    await databaseFactoryFfi.deleteDatabase(path);
    addTearDown(() => databaseFactoryFfi.deleteDatabase(path));
    final newer = await openAppDatabase(databaseFactoryFfi, path);
    await newer.insert('sites', site('s1'));
    await newer.setVersion(999);
    await newer.close();

    await expectLater(openAppDatabase(databaseFactoryFfi, path), throwsA(isA<StateError>()));
    final untouched = await databaseFactoryFfi.openDatabase(path);
    addTearDown(untouched.close);
    expect(await untouched.getVersion(), 999);
    expect((await untouched.query('sites')).single['id'], 's1');
  });
}
