import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/screens/materials_screen.dart';
import 'package:trackit/widgets/chips_editor.dart';
import 'package:trackit/widgets/pick_list_form.dart';

import '../helpers/app_harness.dart';
import '../helpers/manage_helpers.dart';

const seededMaterials = [
  'Dust', 'Coarse Aggregates', 'Cement', 'Bricks', 'Steel', 'Door',
  'Ply / Laminate Sheet', 'Lipping Patti', 'Plumbing Items',
];

void main() {
  setUpAll(sqfliteFfiInit);

  Future<AppHarness> openMaterials(WidgetTester tester, {Future<void> Function(Database)? seed}) =>
      openManageList(tester, (app) => app.l10n.manageMaterials, seed: seed);

  Future<Map<String, Object?>> stored(AppHarness app, String name) => rowByName(app.db, 'materials', name);

  List<String> chips(Map<String, Object?> row, String column) =>
      (jsonDecode(row[column]! as String) as List).cast<String>();

  Future<void> addChip(WidgetTester tester, String group, String text) async {
    await tester.enterText(find.byKey(ChipsEditor.inputKey(group)), text);
    await tester.tap(find.byKey(ChipsEditor.addKey(group)));
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester, AppHarness app) async {
    await tester.ensureVisible(find.text(app.l10n.save));
    await tapText(tester, app.l10n.save);
  }

  testWidgets('lists the nine built-in materials with default unit and size chips', (tester) async {
    final app = await openMaterials(tester);
    // The list is longer than the screen: check the rows built so far, then
    // scroll to the last one.
    final names = activeNames(tester);
    expect(names, seededMaterials.take(names.length));
    expect(subtitleOf(tester, 'Dust'), app.l10n.materialSummary('brass'));
    expect(subtitleOf(tester, 'Cement'), app.l10n.materialSummaryWithSizes('bags', 'OPC 43, OPC 53, PPC'));
    await tester.scrollUntilVisible(find.text('Plumbing Items'), 200, scrollable: find.byType(Scrollable).first);
    expect(activeNames(tester).last, 'Plumbing Items');
  });

  testWidgets('adds a material with its own units and size chips', (tester) async {
    final app = await openMaterials(tester);
    await tapText(tester, app.l10n.addMaterialItem);
    await tester.enterText(find.byKey(PickListForm.nameFieldKey), 'Paint');
    await addChip(tester, MaterialEditScreen.unitsGroup, 'litre');
    await addChip(tester, MaterialEditScreen.unitsGroup, 'can');
    await addChip(tester, MaterialEditScreen.sizesGroup, 'Asian Paints');
    // The first unit added is the default until another is tapped.
    await tapText(tester, 'can');
    await save(tester, app);

    final paint = await stored(app, 'Paint');
    expect(paint['default_unit'], 'can');
    expect(chips(paint, 'unit_options'), ['litre', 'can']);
    expect(chips(paint, 'spec_options'), ['Asian Paints']);
    expect(paint['is_builtin'], 0);
    expect(find.byType(PickListForm), findsNothing);
  });

  testWidgets('a material needs at least one unit', (tester) async {
    final app = await openMaterials(tester);
    await tapText(tester, app.l10n.addMaterialItem);
    await tester.enterText(find.byKey(PickListForm.nameFieldKey), 'Paint');
    await save(tester, app);
    expect(find.text(app.l10n.unitsRequired), findsOneWidget);
    expect(await app.db.query('materials', where: "name = 'Paint'"), isEmpty);
  });

  testWidgets('a unit typed but not added is kept on save', (tester) async {
    final app = await openMaterials(tester);
    await tapText(tester, app.l10n.addMaterialItem);
    await tester.enterText(find.byKey(PickListForm.nameFieldKey), 'Paint');
    await tester.enterText(find.byKey(ChipsEditor.inputKey(MaterialEditScreen.unitsGroup)), 'litre');
    await tester.enterText(find.byKey(ChipsEditor.inputKey(MaterialEditScreen.sizesGroup)), 'Asian Paints');
    await save(tester, app);
    final paint = await stored(app, 'Paint');
    expect(paint['default_unit'], 'litre');
    expect(chips(paint, 'unit_options'), ['litre']);
    expect(chips(paint, 'spec_options'), ['Asian Paints']);
  });

  testWidgets('a duplicate chip is not added twice', (tester) async {
    final app = await openMaterials(tester);
    await tapText(tester, 'Cement');
    await addChip(tester, MaterialEditScreen.unitsGroup, ' BAGS ');
    await addChip(tester, MaterialEditScreen.sizesGroup, 'opc  43');
    await save(tester, app);
    final cement = await stored(app, 'Cement');
    expect(chips(cement, 'unit_options'), ['bags', 'tonne']);
    expect(chips(cement, 'spec_options'), ['OPC 43', 'OPC 53', 'PPC']);
  });

  testWidgets('edits a built-in material: default unit, removes a size chip', (tester) async {
    final app = await openMaterials(tester);
    await tapText(tester, 'Cement');
    await tapText(tester, 'tonne');
    await tester.tap(find.byKey(ChipsEditor.removeKey(MaterialEditScreen.sizesGroup, 'PPC')));
    await tester.pumpAndSettle();
    await save(tester, app);

    final cement = await stored(app, 'Cement');
    expect(cement['default_unit'], 'tonne');
    expect(chips(cement, 'unit_options'), ['bags', 'tonne']);
    expect(chips(cement, 'spec_options'), ['OPC 43', 'OPC 53']);
    expect(subtitleOf(tester, 'Cement'), app.l10n.materialSummaryWithSizes('tonne', 'OPC 43, OPC 53'));
  });

  testWidgets('a custom material unit can be replaced without rewriting past entries', (tester) async {
    final app = await openMaterials(tester, seed: (db) async {
      await insertSite(db, 's', 'Site');
      await db.insert('materials', {
        'id': 'tiles', 'name': 'Tiles', 'default_unit': 'boxes', 'unit_options': '["boxes"]',
        'spec_options': '[]', 'is_builtin': 0, 'sort_order': 10,
      });
      await insertMaterialLog(db, 'old', siteId: 's', materialId: 'tiles', unit: 'boxes');
    });
    await tester.scrollUntilVisible(find.text('Tiles'), 200, scrollable: find.byType(Scrollable).first);
    await tapText(tester, 'Tiles');
    await tester.tap(find.byKey(ChipsEditor.removeKey(MaterialEditScreen.unitsGroup, 'boxes')));
    await tester.pumpAndSettle();
    await save(tester, app);
    expect(find.text(app.l10n.unitsRequired), findsOneWidget);
    await addChip(tester, MaterialEditScreen.unitsGroup, 'pieces');
    await save(tester, app);
    expect((await stored(app, 'Tiles'))['default_unit'], 'pieces');
    expect((await app.db.query('material_logs')).single['unit'], 'boxes');
  });

  testWidgets('the built-in default unit cannot be removed; other units can', (tester) async {
    final app = await openMaterials(tester);
    await tapText(tester, 'Steel');
    expect(find.byKey(ChipsEditor.removeKey(MaterialEditScreen.unitsGroup, 'kg')), findsNothing);
    await tester.tap(find.byKey(ChipsEditor.removeKey(MaterialEditScreen.unitsGroup, 'nos')));
    await tester.pumpAndSettle();
    await save(tester, app);
    expect(chips(await stored(app, 'Steel'), 'unit_options'), ['kg', 'tonne']);
  });

  testWidgets('a duplicate material name is shown as an error', (tester) async {
    final app = await openMaterials(tester);
    await tapText(tester, app.l10n.addMaterialItem);
    await tester.enterText(find.byKey(PickListForm.nameFieldKey), 'cement');
    await addChip(tester, MaterialEditScreen.unitsGroup, 'bags');
    await save(tester, app);
    expect(find.text(app.l10n.materialNameTaken('cement')), findsOneWidget);
  });

  testWidgets('a material with entries offers archive instead of delete', (tester) async {
    final app = await openMaterials(tester, seed: (db) async {
      await insertSite(db, 's', 'Kothrud');
      await insertMaterialLog(db, 'm1', siteId: 's', materialId: await idByName(db, 'materials', 'Dust'));
    });
    await tapText(tester, 'Dust');
    await tester.ensureVisible(find.text(app.l10n.delete));
    await tapText(tester, app.l10n.delete);
    expect(find.text(app.l10n.itemInUseTitle('Dust')), findsOneWidget);
    await tapInDialog(tester, app.l10n.archive);
    expect(activeNames(tester).first, 'Coarse Aggregates');
  });

  testWidgets('an unused built-in material is deleted', (tester) async {
    final app = await openMaterials(tester);
    await tapText(tester, 'Dust');
    await tester.ensureVisible(find.text(app.l10n.delete));
    await tapText(tester, app.l10n.delete);
    await tapInDialog(tester, app.l10n.delete);
    expect(activeNames(tester).first, 'Coarse Aggregates');
    expect(await app.db.query('materials', where: "name = 'Dust'"), isEmpty);
  });

  testWidgets('dragging a material reorders and the order is saved', (tester) async {
    final app = await openMaterials(tester);
    await dragRows(tester, await idByName(app.db, 'materials', 'Cement'), -2.5);
    expect(activeNames(tester).first, 'Cement');
    final rows = await app.db.query('materials', orderBy: 'sort_order');
    expect(rows.first['name'], 'Cement');
  });

  testWidgets('renaming a material keeps its id', (tester) async {
    final app = await openMaterials(tester);
    final id = await idByName(app.db, 'materials', 'Door');
    await tester.scrollUntilVisible(find.text('Door'), 200, scrollable: find.byType(Scrollable).first);
    await tapText(tester, 'Door');
    await tester.enterText(find.byKey(PickListForm.nameFieldKey), 'Door frame');
    await save(tester, app);
    expect(await idByName(app.db, 'materials', 'Door frame'), id);
  });
}
