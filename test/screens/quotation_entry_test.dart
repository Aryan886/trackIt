import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/models/entry_kind.dart';
import 'package:trackit/screens/add_quotation_screen.dart';
import 'package:trackit/screens/day_page.dart';
import 'package:trackit/screens/quotation_form.dart';
import 'package:trackit/screens/quotation_screen.dart';
import 'package:trackit/widgets/day_section.dart';
import 'package:trackit/widgets/quotation_rows.dart';

import 'package:trackit/widgets/entry_view_sheet.dart';

import '../helpers/app_harness.dart';
import '../helpers/manage_helpers.dart';

Future<void> siteAndVendors(Database db) async {
  await insertSite(db, 's', 'Kothrud');
  await insertVendor(db, 'v', 'Shree Traders');
  await insertVendor(db, 'w', 'Om Cement', sortOrder: 1);
}

Future<void> openQuotationSheet(WidgetTester tester, AppHarness app, String material) async {
  await tester.tap(find.byKey(DayPage.addButtonKey));
  await tester.pumpAndSettle();
  await tester.tap(find.text(app.l10n.addQuotation));
  await tester.pumpAndSettle();
  await tapVisible(tester, find.text(app.l10n.materialQuotationType));
  await tester.tap(find.text(material));
  await tester.pumpAndSettle();
}

Future<List<Map<String, Object?>>> quotations(Database db) => db.query('quotations', orderBy: 'created_at, rowid');

Finder quotationsHeader() => find.byKey(DaySection.headerKey(EntryKind.quotations));

/// The row title of the 200 bags of Cement every test quotes.
String cement200(AppHarness app) => app.l10n.materialRowTitle('Cement', '200', 'bags');

TextField rateField(WidgetTester tester) => tester.widget<TextField>(find.byKey(QuotationForm.rateKey));

void main() {
  setUpAll(sqfliteFfiInit);

  testWidgets('labour quote repeats scope without copying contractor or amount', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(
      tester,
      seed: (db) async {
        await siteAndVendors(db);
        await insertContractor(db, 'c', 'Patil');
      },
    );
    final labels = app.l10n;
    await tapVisible(tester, find.byKey(DayPage.addButtonKey));
    await tapVisible(tester, find.text(labels.addQuotation));
    await tapVisible(tester, find.text(labels.labourQuotationType));
    await tapVisible(tester, find.text('RCC'));
    await tester.enterText(find.widgetWithText(TextField, labels.workDescription), 'Roof slab');
    await tapVisible(tester, find.text(labels.lumpSum));
    expect(find.byKey(QuotationForm.quantityKey), findsNothing);
    await tapVisible(tester, find.text('Patil'));
    await tester.enterText(find.byKey(QuotationForm.rateKey), '50000');
    await tapVisible(tester, find.byKey(QuotationForm.saveAnotherKey));
    final row = (await quotations(app.db)).single;
    expect(row['contractor_id'], 'c');
    expect(row['material_id'], isNull);
    expect(row['quantity'], isNull);
    expect(row['pricing_method'], 'lumpSum');
    expect(row['rate_paise'], 5000000);
    expect(find.text('Roof slab'), findsOneWidget);
    expect(rateField(tester).enabled, isFalse);
    expect(rateField(tester).controller!.text, isEmpty);
    await tapVisible(tester, find.text(labels.perDay));
    await tester.enterText(find.byKey(QuotationForm.quantityKey), '3');
    await tapVisible(tester, find.byKey(QuotationForm.skipKey));
    final pending = (await quotations(app.db)).last;
    expect(pending['contractor_id'], isNull);
    expect(pending['unit'], 'day');
    expect(pending['rate_paise'], isNull);
  });

  testWidgets('changing type requires confirmation and keeps common fields', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: siteAndVendors);
    final labels = app.l10n;
    await openQuotationSheet(tester, app, 'Cement');
    await tester.enterText(find.byKey(QuotationForm.quantityKey), '200');
    await tester.enterText(find.widgetWithText(TextField, labels.remarksLabel), 'Keep this');
    await tapVisible(tester, find.byKey(QuotationForm.vendorChipKey('v')));
    await tapVisible(tester, find.byKey(QuotationForm.skipKey));
    await tapVisible(tester, find.text(cement200(app)));
    await tapVisible(tester, find.byKey(EntryViewSheet.editKey));
    await tapVisible(tester, find.text(labels.changeType));
    await tapVisible(tester, find.text(labels.cancel));
    expect(find.text('200'), findsOneWidget);
    await tapVisible(tester, find.text(labels.changeType));
    await tapVisible(tester, find.widgetWithText(FilledButton, labels.changeType));
    await tapVisible(tester, find.text('Electrical'));
    await tapVisible(tester, find.text(labels.lumpSum));
    await tapVisible(tester, find.byKey(QuotationForm.saveKey));
    final row = (await quotations(app.db)).single;
    expect(row['remarks'], 'Keep this');
    expect(row['work_category_id'], await idByName(app.db, 'work_categories', 'Electrical'));
    expect(row['material_id'], isNull);
    expect(row['vendor_id'], isNull);
    expect(row['quantity'], isNull);
  });

  testWidgets('the rate stays locked until a vendor is picked; Save lists it with its amount', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: siteAndVendors);
    await openQuotationSheet(tester, app, 'Cement');

    await tester.enterText(find.byKey(QuotationForm.quantityKey), '200');
    expect(rateField(tester).enabled, isFalse);
    await tapVisible(tester, find.byKey(QuotationForm.vendorChipKey('v')));
    expect(rateField(tester).enabled, isTrue);
    await tester.enterText(find.byKey(QuotationForm.rateKey), '380');
    await tapVisible(tester, find.byKey(QuotationForm.saveKey));

    expect(find.byType(AddQuotationScreen), findsNothing);
    expect(find.descendant(of: quotationsHeader(), matching: find.text('1')), findsOneWidget);
    expect(find.text(cement200(app)), findsOneWidget);
    expect(find.textContaining(app.l10n.ratePerUnit('₹380.00', 'bags')), findsOneWidget);
    expect(find.textContaining('₹76,000.00'), findsOneWidget);
    final row = (await quotations(app.db)).single;
    expect(row['vendor_id'], 'v');
    expect(row['rate_paise'], 38000);
    expect(row['gst_included'], 0);
    expect(row['rate_filled_at'], isNotNull);
  });

  testWidgets('Skip saves it pending, dropping any rate', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: siteAndVendors);
    await openQuotationSheet(tester, app, 'Cement');

    await tester.enterText(find.byKey(QuotationForm.quantityKey), '200');
    await tapVisible(tester, find.byKey(QuotationForm.vendorChipKey('v')));
    await tester.enterText(find.byKey(QuotationForm.rateKey), '380');
    await tapVisible(tester, find.byKey(QuotationForm.skipKey));

    final row = (await quotations(app.db)).single;
    expect(row['rate_paise'], isNull);
    expect(row['vendor_id'], 'v');
    expect(find.text(app.l10n.ratePending), findsOneWidget);
  });

  testWidgets('Save without a rate asks for one or Skip; a blank quantity is refused', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: siteAndVendors);
    await openQuotationSheet(tester, app, 'Cement');

    await tapVisible(tester, find.byKey(QuotationForm.skipKey));
    expect(find.text(app.l10n.quantityError), findsOneWidget);

    await tester.enterText(find.byKey(QuotationForm.quantityKey), '200');
    await tapVisible(tester, find.byKey(QuotationForm.saveKey));
    expect(find.text(app.l10n.rateError), findsOneWidget);
    await tapVisible(tester, find.byKey(QuotationForm.saveAnotherKey));
    expect(find.text(app.l10n.rateError), findsOneWidget);

    await tapVisible(tester, find.byKey(QuotationForm.vendorChipKey('v')));
    await tapVisible(tester, find.byKey(QuotationForm.saveKey));
    expect(find.text(app.l10n.rateError), findsOneWidget);
    expect(await quotations(app.db), isEmpty);
  });

  testWidgets('incl. GST starts at its last-used value', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: siteAndVendors);
    await openQuotationSheet(tester, app, 'Cement');
    await tester.enterText(find.byKey(QuotationForm.quantityKey), '200');
    await tapVisible(tester, find.byKey(QuotationForm.vendorChipKey('v')));
    await tester.enterText(find.byKey(QuotationForm.rateKey), '380');
    await tapVisible(tester, find.byKey(QuotationForm.gstKey));
    await tapVisible(tester, find.byKey(QuotationForm.saveKey));
    expect((await quotations(app.db)).single['gst_included'], 1);
    expect(find.textContaining(app.l10n.gstIncludedShort), findsOneWidget);

    await openQuotationSheet(tester, app, 'Dust');
    expect(tester.widget<SwitchListTile>(find.byKey(QuotationForm.gstKey)).value, isTrue);
  });

  testWidgets('Save + add another vendor keeps the need and clears vendor and rate', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: siteAndVendors);
    await openQuotationSheet(tester, app, 'Cement');
    await tester.enterText(find.byKey(QuotationForm.quantityKey), '200');
    await tapVisible(tester, find.byKey(QuotationForm.unitChipKey('tonne')));
    await tapVisible(tester, find.byKey(QuotationForm.specChipKey('PPC')));
    await tapVisible(tester, find.byKey(QuotationForm.vendorChipKey('v')));
    await tester.enterText(find.byKey(QuotationForm.rateKey), '380');
    await tapVisible(tester, find.byKey(QuotationForm.saveAnotherKey));

    // The sheet is back for the same need.
    expect(find.byKey(QuotationForm.quantityKey), findsOneWidget);
    expect(find.descendant(of: find.byKey(QuotationForm.quantityKey), matching: find.text('200')), findsOneWidget);
    expect(tester.widget<ChoiceChip>(find.byKey(QuotationForm.unitChipKey('tonne'))).selected, isTrue);
    expect(tester.widget<ChoiceChip>(find.byKey(QuotationForm.specChipKey('PPC'))).selected, isTrue);
    expect(tester.widget<ChoiceChip>(find.byKey(QuotationForm.vendorChipKey(null))).selected, isTrue);
    expect(rateField(tester).controller!.text, isEmpty);

    await tapVisible(tester, find.byKey(QuotationForm.vendorChipKey('w')));
    await tester.enterText(find.byKey(QuotationForm.rateKey), '365');
    await tapVisible(tester, find.byKey(QuotationForm.saveKey));

    final rows = await quotations(app.db);
    expect([for (final r in rows) r['vendor_id']], ['v', 'w']);
    expect([for (final r in rows) r['unit']], ['tonne', 'tonne']);
    expect([for (final r in rows) r['spec']], ['PPC', 'PPC']);
    expect([for (final r in rows) r['quantity']], [200.0, 200.0]);
    expect(find.byType(AddQuotationScreen), findsNothing);
    expect(find.descendant(of: quotationsHeader(), matching: find.text('2')), findsOneWidget);
  });

  testWidgets("a quotation does not change the material's default unit", (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: siteAndVendors);
    await openQuotationSheet(tester, app, 'Cement');
    await tester.enterText(find.byKey(QuotationForm.quantityKey), '2');
    await tapVisible(tester, find.byKey(QuotationForm.unitChipKey('tonne')));
    await tapVisible(tester, find.byKey(QuotationForm.skipKey));
    final cement = (await app.db.query('materials', where: 'name = ?', whereArgs: ['Cement'])).single;
    expect(cement['default_unit'], 'bags');
  });

  testWidgets('editing a pending quotation fills its rate; clearing the vendor clears the rate', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: siteAndVendors);
    await openQuotationSheet(tester, app, 'Cement');
    await tester.enterText(find.byKey(QuotationForm.quantityKey), '200');
    await tapVisible(tester, find.byKey(QuotationForm.skipKey));

    await tester.tap(find.text(cement200(app)));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(EntryViewSheet.editKey));
    expect(find.byType(QuotationScreen), findsOneWidget);
    await tapVisible(tester, find.byKey(QuotationForm.vendorChipKey('w')));
    await tester.enterText(find.byKey(QuotationForm.rateKey), '1,250.50');
    await tapVisible(tester, find.byKey(QuotationForm.saveKey));
    var row = (await quotations(app.db)).single;
    expect(row['rate_paise'], 125050);
    expect(row['vendor_id'], 'w');
    expect(find.textContaining('₹2,50,100.00'), findsOneWidget);

    await tester.tap(find.text(cement200(app)));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(EntryViewSheet.editKey));
    await tapVisible(tester, find.byKey(QuotationForm.vendorChipKey(null)));
    expect(rateField(tester).controller!.text, isEmpty);
    await tapVisible(tester, find.byKey(QuotationForm.saveKey));
    row = (await quotations(app.db)).single;
    expect(row['rate_paise'], isNull);
    expect(row['vendor_id'], isNull);
    expect(find.text(app.l10n.ratePending), findsOneWidget);
  });

  testWidgets('deleting a quotation hides it at once and Undo brings it back', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: siteAndVendors);
    await openQuotationSheet(tester, app, 'Cement');
    await tester.enterText(find.byKey(QuotationForm.quantityKey), '200');
    await tapVisible(tester, find.byKey(QuotationForm.skipKey));

    await tester.tap(find.text(cement200(app)));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(EntryViewSheet.editKey));
    await tester.tap(find.byKey(QuotationScreen.deleteKey));
    await tester.pumpAndSettle();
    expect(find.byKey(QuotationRows.rowKey((await quotations(app.db)).single['id']! as String)), findsNothing);
    expect(find.descendant(of: quotationsHeader(), matching: find.text('0')), findsOneWidget);

    await tester.tap(find.text(app.l10n.undo));
    await tester.pumpAndSettle();
    expect(find.text(cement200(app)), findsOneWidget);
    expect(await quotations(app.db), hasLength(1));
  });

  testWidgets('a delete left alone removes the quotation once the snackbar closes', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: siteAndVendors);
    await openQuotationSheet(tester, app, 'Cement');
    await tester.enterText(find.byKey(QuotationForm.quantityKey), '200');
    await tapVisible(tester, find.byKey(QuotationForm.skipKey));

    await tester.tap(find.text(cement200(app)));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(EntryViewSheet.editKey));
    await tester.tap(find.byKey(QuotationScreen.deleteKey));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(await quotations(app.db), isEmpty);
    expect(find.text(cement200(app)), findsNothing);
  });
}
