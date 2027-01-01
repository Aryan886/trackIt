import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/data/database.dart';
import 'package:trackit/data/material_logs_repository.dart';
import 'package:trackit/models/entry_enums.dart';
import 'package:trackit/models/local_date.dart';

import '../helpers/manage_helpers.dart';
import '../helpers/seed.dart';

void main() {
  setUpAll(sqfliteFfiInit);
  late Database db;
  late MaterialLogsRepository repository;
  late String cement;
  const day = LocalDate(2026, 12, 26);

  Future<String> defaultUnit(String id) async =>
      (await db.query('materials', where: 'id = ?', whereArgs: [id])).single['default_unit']! as String;

  MaterialLogDraft draft({
    MaterialLogType type = MaterialLogType.received,
    double quantity = 50,
    String unit = 'bags',
    String? vendorId,
    String? spec,
    String? remarks,
    String siteId = 's',
    LocalDate date = day,
  }) => MaterialLogDraft(
    siteId: siteId,
    date: date,
    type: type,
    materialId: cement,
    quantity: quantity,
    unit: unit,
    spec: spec,
    vendorId: vendorId,
    remarks: remarks,
  );

  setUp(() async {
    db = await openAppDatabase(databaseFactoryFfi, inMemoryDatabasePath);
    await insertSite(db, 's', 'Kothrud');
    await insertSite(db, 't', 'Baner', sortOrder: 1);
    await insertVendor(db, 'v', 'Shree Traders');
    repository = MaterialLogsRepository(db);
    cement = await idByName(db, 'materials', 'Cement');
  });
  tearDown(() => db.close());

  test('a saved entry is listed for its day with material and supplier names', () async {
    await repository.add(draft(vendorId: 'v', spec: ' OPC 53 ', remarks: 'MH12 AB 1234'));
    final entries = await repository.forDay('s', day);
    expect(entries, hasLength(1));
    final entry = entries.single;
    expect(entry.materialName, 'Cement');
    expect(entry.vendorName, 'Shree Traders');
    expect(entry.photoCount, 0);
    expect(entry.log.quantity, 50);
    expect(entry.log.unit, 'bags');
    expect(entry.log.spec, 'OPC 53');
    expect(entry.log.remarks, 'MH12 AB 1234');
    expect(await repository.forDay('s', day.addDays(1)), isEmpty);
    expect(await repository.forDay('t', day), isEmpty);
  });

  test('failed custom log rolls back its unit and default together', () async {
    await db.insert('materials', {
      'id': 'tiles', 'name': 'Tiles', 'default_unit': 'boxes', 'unit_options': '["boxes"]',
      'spec_options': '[]', 'is_builtin': 0, 'sort_order': 10,
    });
    const entry = MaterialLogDraft(
      siteId: 'missing', date: day, materialId: 'tiles', type: MaterialLogType.received,
      unit: 'pieces', quantity: 2, addUnit: true, makeDefault: true,
    );
    await expectLater(repository.add(entry), throwsA(isA<DatabaseException>()));
    final tiles = await rowByName(db, 'materials', 'Tiles');
    expect(tiles['unit_options'], '["boxes"]');
    expect(tiles['default_unit'], 'boxes');
    expect(await db.query('material_logs'), isEmpty);
  });

  test('the same material twice in a day is two entries, in the order saved', () async {
    await repository.add(draft(quantity: 50));
    await repository.add(draft(quantity: 30));
    final entries = await repository.forDay('s', day);
    expect(entries.map((e) => e.log.quantity), [50, 30]);
  });

  test('zero, negative and non-finite quantities are rejected', () async {
    for (final quantity in [0.0, -2.0, double.nan, double.infinity]) {
      expect(
        () => repository.add(draft(quantity: quantity)),
        throwsA(isA<InvalidQuantityException>()),
        reason: '$quantity',
      );
    }
    expect(await repository.forDay('s', day), isEmpty);
  });

  test('a used entry never keeps a supplier', () async {
    await repository.add(draft(type: MaterialLogType.used, vendorId: 'v'));
    final entry = (await repository.forDay('s', day)).single;
    expect(entry.log.vendorId, isNull);
    expect(entry.vendorName, isNull);
  });

  test('a new entry makes its unit the material default', () async {
    await repository.add(draft(unit: 'tonne'));
    expect(await defaultUnit(cement), 'tonne');
  });

  test('a unit that is not one of the material\'s chips never becomes its default', () async {
    await repository.add(draft(unit: 'trip'));
    expect(await defaultUnit(cement), 'bags');
  });

  test('editing an entry changes its fields but not the material default', () async {
    final id = await repository.add(draft(unit: 'bags'));
    await repository.update(id, draft(unit: 'tonne', quantity: 2, type: MaterialLogType.returned, vendorId: 'v'));
    final entry = (await repository.forDay('s', day)).single;
    expect(entry.log.unit, 'tonne');
    expect(entry.log.quantity, 2);
    expect(entry.log.type, MaterialLogType.returned);
    expect(entry.vendorName, 'Shree Traders');
    expect(await defaultUnit(cement), 'bags');
  });

  test('editing the date and site moves the entry', () async {
    final id = await repository.add(draft());
    await repository.update(id, draft(siteId: 't', date: day.addDays(-1)));
    expect(await repository.forDay('s', day), isEmpty);
    expect((await repository.forDay('t', day.addDays(-1))).single.log.id, id);
  });

  test('editing to a zero quantity is rejected and changes nothing', () async {
    final id = await repository.add(draft(quantity: 50));
    expect(() => repository.update(id, draft(quantity: 0)), throwsA(isA<InvalidQuantityException>()));
    expect((await repository.forDay('s', day)).single.log.quantity, 50);
  });

  test('photo count comes from the entry\'s attachments', () async {
    final id = await repository.add(draft());
    for (final order in [0, 1]) {
      await db.insert('attachments', {
        'id': 'a$order',
        'owner_type': 'material_log',
        'owner_id': id,
        'page_order': order,
        'file_path': 'files/2026-12/x.jpg',
        'file_type': 'image',
        'size_bytes': 1,
        'added_at': 0,
      });
    }
    expect((await repository.forDay('s', day)).single.photoCount, 2);
  });
}
