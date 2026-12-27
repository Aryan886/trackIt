import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/models/entry_kind.dart';
import 'package:trackit/screens/material_entry_form.dart';
import 'package:trackit/screens/material_log_screen.dart';
import 'package:trackit/widgets/day_section.dart';
import 'package:trackit/widgets/material_rows.dart';

import 'package:trackit/widgets/entry_view_sheet.dart';

import '../helpers/app_harness.dart';
import '../helpers/manage_helpers.dart';

/// Two sites and one entry: 2 bags of Cement received at Kothrud from
/// Shree Traders, with one photo.
Future<void> seedEntry(Database db) async {
  await insertSite(db, 's', 'Kothrud');
  await insertSite(db, 't', 'Baner', sortOrder: 1);
  await insertVendor(db, 'v', 'Shree Traders');
  final cement = await idByName(db, 'materials', 'Cement');
  await insertMaterialLog(db, 'm', siteId: 's', materialId: cement, vendorId: 'v', unit: 'bags');
  await db.insert('attachments', {
    'id': 'a', 'owner_type': 'material_log', 'owner_id': 'm', 'page_order': 0,
    'file_path': 'files/2026-12/00000000-0000-0000-0000-000000000000.jpg', 'file_type': 'image',
    'size_bytes': 1, 'added_at': 0,
  });
}

Future<Map<String, Object?>?> entry(Database db) async =>
    (await db.query('material_logs', where: 'id = ?', whereArgs: ['m'])).firstOrNull;

Future<void> openEntry(WidgetTester tester) async {
  await tester.tap(find.byKey(MaterialRows.rowKey('m')));
  await tester.pumpAndSettle();
  await tapVisible(tester, find.byKey(EntryViewSheet.editKey));
}

Future<void> deleteEntry(WidgetTester tester) async {
  await openEntry(tester);
  await tester.tap(find.byKey(MaterialLogScreen.deleteKey));
  await tester.pumpAndSettle();
}

Finder materialsCount(String count) =>
    find.descendant(of: find.byKey(DaySection.headerKey(EntryKind.materials)), matching: find.text(count));

void main() {
  setUpAll(sqfliteFfiInit);

  testWidgets('the row shows type, quantity, supplier and photo count', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, openSections: const [EntryKind.materials], seed: seedEntry);
    final row = find.byKey(MaterialRows.rowKey('m'));
    expect(find.descendant(of: row, matching: find.text(app.l10n.materialTypeReceived)), findsOneWidget);
    expect(find.descendant(of: row, matching: find.text(app.l10n.materialRowTitle('Cement', '2', 'bags'))),
        findsOneWidget);
    expect(find.descendant(of: row, matching: find.text('Shree Traders')), findsOneWidget);
    expect(find.byKey(MaterialRows.photoCountKey('m')), findsOneWidget);
  });

  testWidgets('editing an entry saves the new values', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, openSections: const [EntryKind.materials], seed: seedEntry);
    await openEntry(tester);
    expect(find.byType(MaterialLogScreen), findsOneWidget);
    expect(find.text('2'), findsOneWidget);

    await tester.enterText(find.byKey(MaterialEntryForm.quantityKey), '75');
    await tapVisible(tester, find.byKey(MaterialEntryForm.unitChipKey('tonne')));
    await tapVisible(tester, find.byKey(MaterialEntryForm.saveKey));

    expect(find.byType(MaterialLogScreen), findsNothing);
    expect(find.text(app.l10n.materialRowTitle('Cement', '75', 'tonne')), findsOneWidget);
    expect((await entry(app.db))!['quantity'], 75);
    expect((await rowByName(app.db, 'materials', 'Cement'))['default_unit'], 'bags',
        reason: 'editing never changes the default unit');
  });

  testWidgets('editing keeps every decimal of the stored quantity', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, openSections: const [EntryKind.materials], seed: (db) async {
      await seedEntry(db);
      await db.update('material_logs', {'quantity': 2.3456});
    });
    await openEntry(tester);
    expect(find.text('2.3456'), findsOneWidget);
    await tapVisible(tester, find.byKey(MaterialEntryForm.saveKey));
    expect((await entry(app.db))!['quantity'], 2.3456);
  });

  testWidgets('a saved photo removed on edit goes only once the edit is saved', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, openSections: const [EntryKind.materials], seed: seedEntry);
    await openEntry(tester);
    await tapVisible(tester, find.byKey(MaterialEntryForm.removeSavedPhotoKey('a')));
    expect(find.byKey(MaterialEntryForm.removeSavedPhotoKey('a')), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(await app.db.query('attachments'), hasLength(1), reason: 'leaving without saving keeps it');

    await openEntry(tester);
    await tapVisible(tester, find.byKey(MaterialEntryForm.removeSavedPhotoKey('a')));
    await tapVisible(tester, find.byKey(MaterialEntryForm.saveKey));
    expect(await app.db.query('attachments'), isEmpty);
    expect(find.byKey(MaterialRows.photoCountKey('m')), findsNothing);
  });

  testWidgets('editing the site moves the entry off this day page', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, openSections: const [EntryKind.materials], seed: seedEntry);
    await openEntry(tester);
    await tester.tap(find.byKey(MaterialEntryForm.siteKey));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Baner').last);
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(MaterialEntryForm.saveKey));

    expect((await entry(app.db))!['site_id'], 't');
    expect(find.byKey(MaterialRows.rowKey('m')), findsNothing);
    expect(materialsCount('0'), findsOneWidget);
  });

  testWidgets('delete hides the entry at once, and Undo brings it back', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, openSections: const [EntryKind.materials], seed: seedEntry);
    await deleteEntry(tester);

    expect(find.byKey(MaterialRows.rowKey('m')), findsNothing);
    expect(materialsCount('0'), findsOneWidget);
    expect(find.text(app.l10n.entryDeleted), findsOneWidget);

    await tester.tap(find.text(app.l10n.undo));
    await tester.pumpAndSettle();
    expect(find.byKey(MaterialRows.rowKey('m')), findsOneWidget);
    expect(await entry(app.db), isNotNull);
    expect(await app.db.query('attachments'), hasLength(1));
  });

  testWidgets('once the snackbar closes, the entry and its photos are deleted', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, openSections: const [EntryKind.materials], seed: seedEntry);
    await deleteEntry(tester);
    expect(await entry(app.db), isNotNull, reason: 'kept while Undo is offered');

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text(app.l10n.entryDeleted), findsNothing);
    expect(await entry(app.db), isNull);
    expect(await app.db.query('attachments'), isEmpty);
    expect(find.byKey(MaterialRows.rowKey('m')), findsNothing);
  });

  testWidgets('an archived supplier still shows on its old entry', (tester) async {
    phoneScreen(tester);
    await pumpApp(tester, openSections: const [EntryKind.materials], seed: (db) async {
      await seedEntry(db);
      await db.update('vendors', {'archived': 1});
    });
    await openEntry(tester);
    final chip = tester.widget<ChoiceChip>(find.byKey(MaterialEntryForm.vendorChipKey('v')));
    expect(chip.selected, isTrue);
  });
}
