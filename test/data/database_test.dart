import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/data/database.dart';

/// Table and index names exactly as SPEC.md "Data model" lists them.
const expectedTables = {
  'sites', 'materials', 'trades', 'contractors', 'vendors',
  'material_logs', 'labour_counts', 'work_notes', 'quotations',
  'contractor_bills', 'payments', 'attachments',
};
const expectedIndexes = {
  'idx_material_logs_site_date', 'idx_labour_site_date',
  'idx_quotations_site_date', 'idx_quotations_pending',
  'idx_bills_site_date', 'idx_payments_site_date', 'idx_attachments_owner',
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

  test('creates the twelve tables from SPEC', () async {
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

  test('a newer schema version wipes old data and recreates every table', () async {
    final path = p.join(await databaseFactoryFfi.getDatabasesPath(), 'wipe_test.db');
    await databaseFactoryFfi.deleteDatabase(path);
    addTearDown(() => databaseFactoryFfi.deleteDatabase(path));

    final v1 = await openAppDatabase(databaseFactoryFfi, path, version: 1);
    await v1.insert('sites', site('s1'));
    await v1.insert('work_notes', workNote('n1'));
    await v1.close();

    final v2 = await openAppDatabase(databaseFactoryFfi, path, version: 2);
    addTearDown(v2.close);
    expect(await v2.query('sites'), isEmpty);
    expect(await namesOf(v2, 'table'), expectedTables);
  });
}
