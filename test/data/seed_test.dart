import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/data/database.dart';

/// The built-in materials from SPEC "Units by material", in order:
/// name, default unit, unit chips (default included), size chips.
const expectedMaterials = [
  ('Dust', 'brass', ['brass', 'cu ft', 'tonne', 'trip'], <String>[]),
  ('Coarse Aggregates', 'brass', ['brass', 'cu ft', 'tonne', 'trip'], ['10 mm', '20 mm', '40 mm']),
  ('Cement', 'bags', ['bags', 'tonne'], ['OPC 43', 'OPC 53', 'PPC']),
  ('Bricks', 'nos', ['nos', 'trip'], ['Red', 'Fly ash', 'AAC block']),
  ('Steel', 'kg', ['kg', 'tonne', 'nos'], ['8 mm', '10 mm', '12 mm', '16 mm', '20 mm']),
  ('Door', 'nos', ['nos'], ['7 ft x 3 ft']),
  ('Ply / Laminate Sheet', 'sheets', ['sheets', 'sq ft'], ['6 mm', '12 mm', '18 mm', '8 x 4 ft']),
  ('Lipping Patti', 'running ft', ['running ft', 'nos'], <String>[]),
  ('Plumbing Items', 'nos', ['nos', 'm', 'ft'], <String>[]),
];

const expectedTrades = ['Mason', 'Helper', 'Carpenter', 'Plumber', 'Electrician', 'Painter', 'Bar bender'];

Future<void> expectSeeded(Database db) async {
  final materials = await db.query('materials', orderBy: 'sort_order');
  expect([
    for (final m in materials)
      [
        m['name'],
        m['default_unit'],
        jsonDecode(m['unit_options']! as String),
        jsonDecode(m['spec_options']! as String),
      ],
  ], [for (final (name, unit, units, specs) in expectedMaterials) [name, unit, units, specs]]);
  expect(materials.every((m) => m['is_builtin'] == 1 && m['archived'] == 0), isTrue);

  final trades = await db.query('trades', orderBy: 'sort_order');
  expect([for (final t in trades) t['name']], expectedTrades);
  expect(trades.every((t) => t['is_builtin'] == 1 && t['archived'] == 0), isTrue);

  expect(await db.query('contractors'), isEmpty);
  expect(await db.query('vendors'), isEmpty);
}

void main() {
  setUpAll(sqfliteFfiInit);

  test('a fresh database holds exactly the 9 built-in materials and 7 trades', () async {
    final db = await openAppDatabase(databaseFactoryFfi, inMemoryDatabasePath);
    addTearDown(db.close);
    await expectSeeded(db);
  });

  test('reopening the database does not seed twice', () async {
    final path = p.join(await databaseFactoryFfi.getDatabasesPath(), 'reseed_test.db');
    await databaseFactoryFfi.deleteDatabase(path);
    addTearDown(() => databaseFactoryFfi.deleteDatabase(path));

    await (await openAppDatabase(databaseFactoryFfi, path)).close();
    final again = await openAppDatabase(databaseFactoryFfi, path);
    addTearDown(again.close);
    await expectSeeded(again);
  });

  test('a deleted built-in stays gone after reopening', () async {
    final path = p.join(await databaseFactoryFfi.getDatabasesPath(), 'deleted_builtin_test.db');
    await databaseFactoryFfi.deleteDatabase(path);
    addTearDown(() => databaseFactoryFfi.deleteDatabase(path));

    final first = await openAppDatabase(databaseFactoryFfi, path);
    await first.delete('trades', where: "name = 'Painter'");
    await first.delete('materials', where: "name = 'Door'");
    await first.close();

    final again = await openAppDatabase(databaseFactoryFfi, path);
    addTearDown(again.close);
    expect(await again.query('trades', where: "name = 'Painter'"), isEmpty);
    expect(await again.query('materials', where: "name = 'Door'"), isEmpty);
    expect(await again.query('trades'), hasLength(6));
  });

  test('a schema-version wipe seeds the built-ins again', () async {
    final path = p.join(await databaseFactoryFfi.getDatabasesPath(), 'wipe_seed_test.db');
    await databaseFactoryFfi.deleteDatabase(path);
    addTearDown(() => databaseFactoryFfi.deleteDatabase(path));

    final v1 = await openAppDatabase(databaseFactoryFfi, path, version: 1);
    await v1.delete('trades');
    await v1.close();

    final v2 = await openAppDatabase(databaseFactoryFfi, path, version: 2);
    addTearDown(v2.close);
    await expectSeeded(v2);
  });

  test('contractors and vendors have a sort order', () async {
    final db = await openAppDatabase(databaseFactoryFfi, inMemoryDatabasePath);
    addTearDown(db.close);
    for (final table in ['contractors', 'vendors']) {
      final columns = await db.rawQuery('PRAGMA table_info($table)');
      expect(columns.map((c) => c['name']), contains('sort_order'), reason: table);
    }
  });
}
