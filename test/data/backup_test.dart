import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/data/database.dart';
import 'package:trackit/data/schema.dart';
import 'package:trackit/services/backup_service.dart';

import '../helpers/seed.dart';

void main() {
  sqfliteFfiInit();
  late Directory root;
  late Database db;
  late BackupService service;
  late int free;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('trackit-test-');
    db = await openAppDatabase(databaseFactoryFfi, p.join(root.path, 'trackit.db'));
    free = 1000000000;
    service = BackupService(db, root, root, databaseFactoryFfi, freeBytes: (_) async => free);
  });

  tearDown(() async {
    await db.close();
    await root.delete(recursive: true);
  });

  test('a fresh install restores WAL data and files and replaces existing records', () async {
    await db.rawQuery('PRAGMA journal_mode=WAL');
    await insertSite(db, 'site', 'North');
    await insertWorkNote(db, 'work', siteId: 'site');
    const path = 'files/2026-12/aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa.jpg';
    final photo = File(p.join(root.path, path));
    await photo.create(recursive: true);
    final content = 'photo' * 60000;
    await photo.writeAsString(content);
    await db.insert('attachments', {
      'id': 'photo',
      'owner_type': 'work_note',
      'owner_id': 'work',
      'page_order': 0,
      'file_path': path,
      'file_type': 'jpg',
      'size_bytes': content.length,
      'added_at': 0,
    });
    final zip = await service.create((_, _) async => fail('unexpected warning'));
    final install = await root.createTemp('fresh-');
    final fresh = await openAppDatabase(databaseFactoryFfi, p.join(install.path, 'trackit.db'));
    try {
      await insertSite(fresh, 'old', 'Old');
      final old = await File(p.join(install.path, 'files', 'old.jpg')).create(recursive: true);
      await BackupService(fresh, install, install, databaseFactoryFfi).restore(zip!);
      expect((await fresh.query('sites')).single['name'], 'North');
      expect((await fresh.query('attachments')).single['file_path'], path);
      expect(await File(p.join(install.path, path)).readAsString(), content);
      expect(old.existsSync(), isFalse);
    } finally {
      await fresh.close();
    }
  });

  test('a v4 backup restores the optional ID and payment proof', () async {
    await insertSite(db, 'site', 'North');
    await db.insert('payments', {
      'id': 'p', 'site_id': 'site', 'log_date': '2026-12-26', 'payee_type': 'other', 'payee_name': 'Tea',
      'mode': 'upi', 'amount_paise': 125050, 'created_at': 0, 'updated_at': 0, 'upi_transaction_id': '00123',
    });
    const path = 'files/2026-12/aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa.jpg';
    final proof = await File(p.join(root.path, path)).create(recursive: true);
    await proof.writeAsString('proof');
    await db.insert('attachments', {
      'id': 'proof', 'owner_type': 'payment', 'owner_id': 'p', 'page_order': 0, 'file_path': path,
      'file_type': 'image', 'size_bytes': 5, 'added_at': 0,
    });
    final zip = await service.create((_, _) async => true);
    await db.delete('payments');
    await db.delete('attachments');
    await proof.delete();
    await service.restore(zip!);
    expect((await db.query('payments')).single['upi_transaction_id'], '00123');
    expect((await db.query('attachments')).single['owner_id'], 'p');
    expect(await proof.readAsString(), 'proof');
  });

  test('a fresh install restores a diary migrated from v1', () async {
    final path = p.join(root.path, 'old.db');
    final old = await openAppDatabase(databaseFactoryFfi, path);
    await old.execute('DROP TABLE payments');
    await old.execute(legacyPayments);
    await old.execute('DROP TABLE quotations');
    await old.execute('DROP TABLE work_categories');
    await old.execute(legacyQuotations);
    for (final table in ['contractors', 'vendors']) {
      await old.execute('ALTER TABLE $table DROP COLUMN sort_order');
      await old.insert(table, {'id': 'a', 'name': 'Anil'});
    }
    await old.setVersion(1);
    await old.close();

    final migrated = await openAppDatabase(databaseFactoryFfi, path);
    addTearDown(migrated.close);
    final backup = BackupService(migrated, root, root, databaseFactoryFfi, freeBytes: (_) async => free);
    final zip = await backup.create((_, _) async => true);
    await service.restore(zip!);
    expect((await db.query('vendors')).single['name'], 'Anil');
    expect((await db.query('contractors')).single['sort_order'], 0);
  });

  test('restoring v3 keeps paid amounts and leaves UPI IDs empty', () async {
    final old = await openAppDatabase(databaseFactoryFfi, p.join(root.path, 'v3.db'));
    addTearDown(old.close);
    await old.execute('DROP TABLE payments');
    await old.execute(legacyPayments);
    await old.setVersion(3);
    await insertSite(old, 'site', 'North');
    await old.insert('payments', {
      'id':'p', 'site_id':'site', 'log_date':'2026-12-26', 'payee_type':'other', 'payee_name':'Tea',
      'mode':'upi', 'amount_paise':125050, 'created_at':0, 'updated_at':0,
    });
    final backup = BackupService(old, root, root, databaseFactoryFfi, freeBytes: (_) async => free);
    final zip = await backup.create((_, _) async => true);
    await service.restore(zip!);
    final payment = (await db.query('payments')).single;
    expect(payment['amount_paise'], 125050);
    expect(payment, containsPair('upi_transaction_id', null));
  });

  test('restoring v2 seeds categories and preserves pending materials', () async {
    final old = await openAppDatabase(databaseFactoryFfi, p.join(root.path, 'v2.db'));
    addTearDown(old.close);
    await old.execute('DROP TABLE payments');
    await old.execute(legacyPayments);
    await old.execute('DROP TABLE quotations');
    await old.execute('DROP TABLE work_categories');
    await old.execute(legacyQuotations);
    await old.setVersion(2);
    await insertSite(old, 'site', 'North');
    await old.insert('quotations', {
      'id': 'pending', 'site_id': 'site', 'log_date': '2026-12-26',
      'material_id': (await old.query('materials')).first['id'],
      'quantity': 2, 'unit': 'bags', 'created_at': 0, 'updated_at': 0,
    });
    final backup = BackupService(old, root, root, databaseFactoryFfi, freeBytes: (_) async => free);
    final zip = await backup.create((_, _) async => true);
    await service.restore(zip!);
    expect(await db.query('work_categories'), hasLength(7));
    expect((await db.query('quotations')).single['pricing_method'], 'unit');
  });

  test('missing files prevent sharing an unrestorable backup', () async {
    await db.insert('attachments', {
      'id': 'missing',
      'owner_type': 'work_note',
      'owner_id': 'work',
      'page_order': 0,
      'file_path': 'files/2026-12/aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa.jpg',
      'file_type': 'jpg',
      'size_bytes': 12,
      'added_at': 0,
    });
    await expectLater(service.create((_, _) async => true), throwsFormatException);
    final truncated = File(p.join(root.path, 'files', '2026-12', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa.jpg'));
    await truncated.create(recursive: true);
    await expectLater(service.create((_, _) async => true), throwsFormatException);
  });

  test('release only removes the picker cache copy', () async {
    final original = await File(p.join(root.path, 'backup.zip')).create();
    final picked = await File(p.join(root.path, 'file_picker', 'copy.zip')).create(recursive: true);
    await service.releasePick(original);
    await service.releasePick(picked);
    expect(original.existsSync(), isTrue);
    expect(picked.existsSync(), isFalse);
  });

  test('an incompatible backup leaves current records and files intact', () async {
    await db.setVersion(99);
    final zip = await service.create((_, _) async => true);
    await db.setVersion(schemaVersion);
    await insertSite(db, 'live', 'South');
    final file = await File(p.join(root.path, 'files', 'live.jpg')).create(recursive: true);
    await expectLater(service.restore(zip!), throwsFormatException);
    expect((await db.query('sites')).single['name'], 'South');
    expect(file.existsSync(), isTrue);
  });

  test('corrupt data cannot overwrite a site', () async {
    final zip = await service.create((_, _) async => true);
    final bytes = await zip!.readAsBytes();
    bytes[100] ^= 1;
    await zip.writeAsBytes(bytes);
    await insertSite(db, 'live', 'South');
    await expectLater(service.restore(zip), throwsFormatException);
    expect((await db.query('sites')).single['name'], 'South');
  });

  test('startup rolls back a file swap interrupted before commit', () async {
    final old = File(p.join(root.path, '.restore', 'previous', 'old.jpg'));
    await old.create(recursive: true);
    final incoming = File(p.join(root.path, 'files', 'new.jpg'));
    await incoming.create(recursive: true);
    await service.recoverRestore();
    expect(File(p.join(root.path, 'files', 'old.jpg')).existsSync(), isTrue);
    expect(incoming.existsSync(), isFalse);
  });

  test('declining the space warning writes nothing', () async {
    free = 1;
    final before = root.listSync().map((file) => file.path).toList();
    final result = await service.create((needed, available) async {
      expect(needed, greaterThanOrEqualTo(2 * await File(db.path).length()));
      expect(available, 1);
      return false;
    });
    expect(result, isNull);
    expect(root.listSync().map((file) => file.path), unorderedEquals(before));
  });
}
