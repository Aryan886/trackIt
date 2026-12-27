import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/screens/vendors_screen.dart';
import 'package:trackit/widgets/pick_list_form.dart';

import '../helpers/app_harness.dart';
import '../helpers/manage_helpers.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  Future<void> twoVendors(Database db) async {
    await insertVendor(db, 'v1', 'Shree Traders', phone: '98220 11111', sortOrder: 0);
    await insertVendor(db, 'v2', 'Balaji Cement', sortOrder: 1);
  }

  Future<AppHarness> openVendors(WidgetTester tester, {Future<void> Function(Database)? seed}) =>
      openManageList(tester, (app) => app.l10n.manageVendors, seed: seed ?? twoVendors);

  testWidgets('a fresh install has no vendors', (tester) async {
    final app = await openVendors(tester, seed: (_) async {});
    expect(activeNames(tester), isEmpty);
    expect(find.text(app.l10n.vendorsEmpty), findsOneWidget);
  });

  testWidgets('lists vendors in order with their phone', (tester) async {
    await openVendors(tester);
    expect(activeNames(tester), ['Shree Traders', 'Balaji Cement']);
    expect(subtitleOf(tester, 'Shree Traders'), '98220 11111');
    expect(subtitleOf(tester, 'Balaji Cement'), isNull);
  });

  testWidgets('adds a vendor with a phone at the end', (tester) async {
    final app = await openVendors(tester);
    await tapText(tester, app.l10n.addVendor);
    await tester.enterText(find.byKey(PickListForm.nameFieldKey), 'Om Steel');
    await tester.enterText(find.byKey(VendorEditScreen.phoneFieldKey), ' 98765 43210 ');
    await tapText(tester, app.l10n.save);
    expect(activeNames(tester), ['Shree Traders', 'Balaji Cement', 'Om Steel']);
    expect(subtitleOf(tester, 'Om Steel'), '98765 43210');
  });

  testWidgets('a duplicate vendor name is shown as an error', (tester) async {
    final app = await openVendors(tester);
    await tapText(tester, app.l10n.addVendor);
    await tester.enterText(find.byKey(PickListForm.nameFieldKey), 'shree  traders');
    await tapText(tester, app.l10n.save);
    expect(find.text(app.l10n.vendorNameTaken('shree traders')), findsOneWidget);
  });

  testWidgets('renames a vendor and clears its phone', (tester) async {
    final app = await openVendors(tester);
    await tapText(tester, 'Shree Traders');
    await tester.enterText(find.byKey(PickListForm.nameFieldKey), 'Shree Traders Baner');
    await tester.enterText(find.byKey(VendorEditScreen.phoneFieldKey), '');
    await tapText(tester, app.l10n.save);
    expect(activeNames(tester).first, 'Shree Traders Baner');
    expect(subtitleOf(tester, 'Shree Traders Baner'), isNull);
  });

  testWidgets('a vendor that supplied material offers archive instead of delete', (tester) async {
    final app = await openVendors(tester, seed: (db) async {
      await twoVendors(db);
      await insertSite(db, 's', 'Kothrud');
      await insertMaterialLog(db, 'm1',
          siteId: 's', materialId: await idByName(db, 'materials', 'Cement'), vendorId: 'v2');
    });
    await tapText(tester, 'Balaji Cement');
    await tapText(tester, app.l10n.delete);
    await tapInDialog(tester, app.l10n.archive);
    expect(activeNames(tester), ['Shree Traders']);
    expect(find.text(app.l10n.archivedGroup(1)), findsOneWidget);
  });

  testWidgets('an unused vendor is deleted', (tester) async {
    final app = await openVendors(tester);
    await tapText(tester, 'Balaji Cement');
    await tapText(tester, app.l10n.delete);
    await tapInDialog(tester, app.l10n.delete);
    expect(activeNames(tester), ['Shree Traders']);
  });

  testWidgets('dragging a vendor reorders and the order is saved', (tester) async {
    final app = await openVendors(tester);
    await dragRows(tester, 'v2', -1.5);
    expect(activeNames(tester), ['Balaji Cement', 'Shree Traders']);
    final stored = await app.db.query('vendors', orderBy: 'sort_order');
    expect(stored.map((r) => r['name']), ['Balaji Cement', 'Shree Traders']);
  });
}
