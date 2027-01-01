import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/models/entry_enums.dart';
import 'package:trackit/models/entry_kind.dart';
import 'package:trackit/screens/add_material_screen.dart';
import 'package:trackit/screens/day_page.dart';
import 'package:trackit/screens/material_entry_form.dart';
import 'package:trackit/screens/materials_screen.dart';
import 'package:trackit/screens/vendors_screen.dart';
import 'package:trackit/widgets/day_section.dart';
import 'package:trackit/widgets/material_rows.dart';
import 'package:trackit/widgets/pick_list_form.dart';

import '../helpers/app_harness.dart';
import '../helpers/manage_helpers.dart';

Future<void> oneSite(Database db) => insertSite(db, 's', 'Kothrud');

Future<void> openGrid(WidgetTester tester, AppHarness app) async {
  await tester.tap(find.byKey(DayPage.addButtonKey));
  await tester.pumpAndSettle();
  await tester.tap(find.text(app.l10n.addMaterial));
  await tester.pumpAndSettle();
}

Future<void> openSheet(WidgetTester tester, AppHarness app, String material) async {
  await openGrid(tester, app);
  await tester.tap(find.text(material));
  await tester.pumpAndSettle();
}

Future<List<Map<String, Object?>>> logs(Database db) => db.query('material_logs', orderBy: 'created_at, rowid');

Finder materialsHeader() => find.byKey(DaySection.headerKey(EntryKind.materials));

void main() {
  setUpAll(sqfliteFfiInit);

  testWidgets('the grid lists built-in materials first, then custom, then New material', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(
      tester,
      seed: (db) async {
        await oneSite(db);
        await db.insert('materials', {
          'id': 'c',
          'name': 'Tiles',
          'default_unit': 'boxes',
          'unit_options': '["boxes"]',
          'spec_options': '[]',
          'is_builtin': 0,
          'sort_order': -1,
        });
        await db.update('materials', {'archived': 1}, where: 'name = ?', whereArgs: ['Door']);
      },
    );
    await openGrid(tester, app);

    final labels = tester
        .widgetList<Text>(find.descendant(of: find.byType(AddMaterialScreen), matching: find.byType(Text)))
        .map((t) => t.data)
        .where((t) => t != app.l10n.materialGridTitle)
        .toList();
    expect(labels.first, 'Dust');
    expect(labels.indexOf('Tiles'), greaterThan(labels.indexOf('Plumbing Items')));
    expect(labels.last, app.l10n.newMaterial);
    expect(labels, isNot(contains('Door')));
  });

  testWidgets('saving an entry lists it in the Materials section and remembers the type', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: oneSite);
    await openSheet(tester, app, 'Cement');
    await tester.enterText(find.byKey(MaterialEntryForm.quantityKey), '50');
    await tapVisible(tester, find.byKey(MaterialEntryForm.specChipKey('OPC 53')));
    await tapVisible(tester, find.byKey(MaterialEntryForm.saveKey));

    expect(find.byType(AddMaterialScreen), findsNothing);
    expect(find.descendant(of: materialsHeader(), matching: find.text('1')), findsOneWidget);
    expect(find.text(app.l10n.materialRowTitle('Cement', '50', 'bags')), findsOneWidget);
    expect(find.text('OPC 53'), findsOneWidget);
    final saved = (await logs(app.db)).single;
    expect(saved['type'], 'received');
    expect(saved['spec'], 'OPC 53');
    expect(saved['log_date'], seedDate);
    expect(app.lastUsed.materialType, MaterialLogType.received);
  });

  testWidgets('a zero quantity is rejected and nothing is saved', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: oneSite);
    await openSheet(tester, app, 'Cement');
    await tester.enterText(find.byKey(MaterialEntryForm.quantityKey), '0');
    await tapVisible(tester, find.byKey(MaterialEntryForm.saveKey));

    expect(find.text(app.l10n.quantityError), findsOneWidget);
    expect(await logs(app.db), isEmpty);
  });

  testWidgets('the last-used type is preselected, and Used hides the supplier', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(
      tester,
      seed: (db) async {
        await oneSite(db);
        await insertVendor(db, 'v', 'Shree Traders');
      },
      prefsValues: {'last_material_type': 'used'},
    );
    await openSheet(tester, app, 'Cement');

    final usedChip = tester.widget<ChoiceChip>(find.byKey(MaterialEntryForm.typeChipKey(MaterialLogType.used)));
    expect(usedChip.selected, isTrue);
    expect(find.text('Shree Traders'), findsNothing);

    await tapVisible(tester, find.byKey(MaterialEntryForm.typeChipKey(MaterialLogType.returned)));
    expect(find.text('Shree Traders'), findsOneWidget);
  });

  testWidgets('custom material unit can be changed when only one is configured', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: (db) async {
      await oneSite(db);
      await db.insert('materials', {
        'id': 'tiles', 'name': 'Tiles', 'default_unit': 'boxes', 'unit_options': '["boxes"]',
        'spec_options': '[]', 'is_builtin': 0, 'sort_order': 10,
      });
    });
    await openSheet(tester, app, 'Tiles');
    expect(find.byKey(MaterialEntryForm.unitChipKey('boxes')), findsOneWidget);
    await tapVisible(tester, find.text(app.l10n.addUnitLabel));
    final input = find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField));
    await tester.enterText(input, ' pieces ');
    await tester.pumpAndSettle();
    await tester.tap(find.text(app.l10n.addChip));
    await tester.pumpAndSettle();
    expect(tester.widget<ChoiceChip>(find.byKey(MaterialEntryForm.unitChipKey('pieces'))).selected, isTrue);
    await tester.enterText(find.byKey(MaterialEntryForm.quantityKey), '12');
    await tapVisible(tester, find.byKey(MaterialEntryForm.saveKey));
    expect((await logs(app.db)).single['unit'], 'pieces');
    expect((await rowByName(app.db, 'materials', 'Tiles'))['default_unit'], 'boxes');

    await openSheet(tester, app, 'Tiles');
    expect(tester.widget<ChoiceChip>(find.byKey(MaterialEntryForm.unitChipKey('boxes'))).selected, isTrue);
    await tapVisible(tester, find.byKey(MaterialEntryForm.unitChipKey('pieces')));
    await tapVisible(tester, find.text(app.l10n.makeDefaultUnit));
    await tester.enterText(find.byKey(MaterialEntryForm.quantityKey), '4');
    await tapVisible(tester, find.byKey(MaterialEntryForm.saveKey));
    expect((await rowByName(app.db, 'materials', 'Tiles'))['default_unit'], 'pieces');
    expect((await logs(app.db)).first['quantity'], 12);
  });

  testWidgets('the unit picked on a new entry becomes the material default', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: oneSite);
    await openSheet(tester, app, 'Cement');
    await tester.enterText(find.byKey(MaterialEntryForm.quantityKey), '2.5');
    await tapVisible(tester, find.byKey(MaterialEntryForm.unitChipKey('tonne')));
    await tapVisible(tester, find.byKey(MaterialEntryForm.saveKey));

    expect((await logs(app.db)).single['unit'], 'tonne');
    expect((await rowByName(app.db, 'materials', 'Cement'))['default_unit'], 'tonne');
    expect(find.text(app.l10n.materialRowTitle('Cement', '2.5', 'tonne')), findsOneWidget);
  });

  testWidgets('Save + add another saves and goes back to the grid', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: oneSite);
    await openSheet(tester, app, 'Cement');
    await tester.enterText(find.byKey(MaterialEntryForm.quantityKey), '50');
    await tapVisible(tester, find.byKey(MaterialEntryForm.saveAnotherKey));

    expect(find.byType(AddMaterialScreen), findsOneWidget);
    expect(find.byType(MaterialEntryForm), findsNothing);
    expect(await logs(app.db), hasLength(1));
  });

  testWidgets('a supplier picked from the vendors shows on the row', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(
      tester,
      seed: (db) async {
        await oneSite(db);
        await insertVendor(db, 'v', 'Shree Traders');
      },
    );
    await openSheet(tester, app, 'Cement');
    await tester.enterText(find.byKey(MaterialEntryForm.quantityKey), '50');
    await tapVisible(tester, find.byKey(MaterialEntryForm.vendorChipKey('v')));
    await tapVisible(tester, find.byKey(MaterialEntryForm.saveKey));

    expect((await logs(app.db)).single['vendor_id'], 'v');
    expect(find.text('Shree Traders'), findsOneWidget);
  });

  testWidgets('New vendor adds a vendor and picks it', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: oneSite);
    await openSheet(tester, app, 'Cement');
    await tapVisible(tester, find.byKey(MaterialEntryForm.newVendorKey));
    expect(find.byType(VendorEditScreen), findsOneWidget);
    await tester.enterText(find.byKey(PickListForm.nameFieldKey), 'Balaji Bricks');
    await tester.tap(find.text(app.l10n.save));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(MaterialEntryForm.quantityKey), '50');
    await tapVisible(tester, find.byKey(MaterialEntryForm.saveKey));
    final vendorId = (await logs(app.db)).single['vendor_id'];
    final vendor = await app.db.query('vendors', where: 'id = ?', whereArgs: [vendorId]);
    expect(vendor.single['name'], 'Balaji Bricks');
  });

  testWidgets('New material opens the material form, then the entry sheet for it', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: oneSite);
    await openGrid(tester, app);
    await tapVisible(tester, find.text(app.l10n.newMaterial));
    expect(find.byType(MaterialEditScreen), findsOneWidget);
    await tester.enterText(find.byKey(PickListForm.nameFieldKey), 'Tiles');
    await tester.enterText(find.byKey(const ValueKey('chips-units-input')), 'boxes');
    await tester.tap(find.text(app.l10n.save));
    await tester.pumpAndSettle();

    expect(find.byType(MaterialEntryForm), findsOneWidget);
    await tester.enterText(find.byKey(MaterialEntryForm.quantityKey), '12');
    await tapVisible(tester, find.byKey(MaterialEntryForm.saveKey));
    expect(find.text(app.l10n.materialRowTitle('Tiles', '12', 'boxes')), findsOneWidget);
  });

  testWidgets('photos picked on the sheet are attached to the entry', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: oneSite);
    await openSheet(tester, app, 'Cement');
    await tester.enterText(find.byKey(MaterialEntryForm.quantityKey), '50');
    await tapVisible(tester, find.byKey(MaterialEntryForm.addPhotoKey));
    await tester.tap(find.text(app.l10n.photoGallery));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(MaterialEntryForm.saveKey));

    expect(app.attachments.added, [pickedPhoto]);
    final id = (await logs(app.db)).single['id'];
    final rows = await app.db.query('attachments', where: 'owner_id = ?', whereArgs: [id]);
    expect(rows.single['owner_type'], 'material_log');
    expect(find.byKey(MaterialRows.photoCountKey(id! as String)), findsOneWidget);
  });

  testWidgets('two entries of one material, type and unit show a day total', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: oneSite);
    for (final quantity in ['50', '30']) {
      await openSheet(tester, app, 'Cement');
      await tester.enterText(find.byKey(MaterialEntryForm.quantityKey), quantity);
      await tapVisible(tester, find.byKey(MaterialEntryForm.saveKey));
    }

    expect(find.byKey(MaterialRows.totalsKey), findsOneWidget);
    expect(
      find.text(app.l10n.materialTotalLine('Cement', app.l10n.materialTypeReceived, '80', 'bags')),
      findsOneWidget,
    );
  });

  testWidgets('one entry per group shows no day total', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: oneSite);
    await openSheet(tester, app, 'Cement');
    await tester.enterText(find.byKey(MaterialEntryForm.quantityKey), '50');
    await tapVisible(tester, find.byKey(MaterialEntryForm.saveKey));
    expect(find.byKey(MaterialRows.totalsKey), findsNothing);
  });
}
