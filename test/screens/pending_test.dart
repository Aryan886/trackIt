import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/screens/day_page.dart';
import 'package:trackit/screens/fill_rate_sheet.dart';
import 'package:trackit/screens/home_shell.dart';
import 'package:trackit/screens/pending_screen.dart';
import 'package:trackit/screens/quotation_form.dart';

import '../helpers/app_harness.dart';
import '../helpers/manage_helpers.dart';

/// A pending quotation of 200 bags of Cement, optionally from [vendorId].
Future<void> insertPending(Database db, String id, {required String siteId, required String date, String? vendorId}) async =>
    insertQuotation(db, id,
        siteId: siteId, date: date, vendorId: vendorId, materialId: await idByName(db, 'materials', 'Cement'));

Future<void> sitesWithPending(Database db) async {
  await insertSite(db, 's', 'Kothrud');
  await insertSite(db, 't', 'Baner', sortOrder: 1);
  await insertSite(db, 'x', 'Wakad', sortOrder: 2, archived: true);
  await insertVendor(db, 'v', 'Shree Traders');
  await insertPending(db, 'k1', siteId: 's', date: '2026-12-24');
  await insertPending(db, 'b1', siteId: 't', date: '2026-12-20', vendorId: 'v');
  await insertPending(db, 'w1', siteId: 'x', date: '2026-12-22');
  await insertPending(db, 'k0', siteId: 's', date: '2026-12-23');
}

Finder pendingBadge() => find.descendant(of: find.byType(NavigationBar), matching: find.byType(Badge));

String badgeText(WidgetTester tester) =>
    (tester.widget<Badge>(pendingBadge()).label! as Text).data!;

void main() {
  setUpAll(sqfliteFfiInit);

  testWidgets('labour and incomplete material quotes open the full editor', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: (db) async {
      await insertSite(db, 's', 'Kothrud');
      await insertPending(db, 'material', siteId: 's', date: '2026-12-24');
      await db.update('quotations', {'quantity': null});
      await db.insert('quotations', {
        'id': 'work',
        'site_id': 's',
        'log_date': '2026-12-24',
        'work_category_id': (await db.query('work_categories', limit: 1)).first['id'],
        'pricing_method': 'lumpSum',
        'created_at': 1,
        'updated_at': 1,
      });
    });
    await tester.tap(navTab(app.l10n.navPending));
    await tester.pumpAndSettle();
    for (final id in ['work', 'material']) {
      await tester.tap(find.byKey(PendingScreen.rowKey(id)));
      await tester.pumpAndSettle();
      expect(find.byType(QuotationForm), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('the tab badge counts every pending quotation', (tester) async {
    phoneScreen(tester);
    await pumpApp(tester, seed: sitesWithPending);
    expect(badgeText(tester), '4');
  });

  testWidgets('no badge when nothing is pending, and the tab says so', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: (db) => insertSite(db, 's', 'Kothrud'));
    expect(pendingBadge(), findsNothing);
    await tester.tap(navTab(app.l10n.navPending));
    await tester.pumpAndSettle();
    expect(find.text(app.l10n.pendingEmpty), findsOneWidget);
  });

  testWidgets('pending rows are grouped by site, oldest site first, archived sites tagged', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: sitesWithPending);
    await tester.tap(navTab(app.l10n.navPending));
    await tester.pumpAndSettle();

    final headers = [
      for (final name in ['Baner', 'Wakad', 'Kothrud']) tester.getTopLeft(find.byKey(PendingScreen.groupKey(name))).dy,
    ];
    expect(headers, orderedEquals([...headers]..sort()));
    expect(find.text(app.l10n.archivedTag), findsOneWidget);
    expect(tester.getTopLeft(find.byKey(PendingScreen.rowKey('k0'))).dy,
        lessThan(tester.getTopLeft(find.byKey(PendingScreen.rowKey('k1'))).dy));
    expect(find.text(app.l10n.pendingRowDate('Sun, 20 Dec 2026', 'Shree Traders')), findsOneWidget);
    expect(find.text(app.l10n.pendingRowDate('Thu, 24 Dec 2026', app.l10n.noVendorYet)), findsOneWidget);
  });

  testWidgets('filling a rate moves it out of Pending, keeps its date and sets the filled time', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: sitesWithPending);
    await tester.tap(navTab(app.l10n.navPending));
    await tester.pumpAndSettle();
    app.clock.now = DateTime(2026, 12, 26, 17, 30);

    await tester.tap(find.byKey(PendingScreen.rowKey('k1')));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(FillRateSheet.saveKey));
    expect(find.text(app.l10n.vendorRequired), findsOneWidget);

    await tapVisible(tester, find.byKey(FillRateSheet.vendorChipKey('v')));
    await tester.enterText(find.byKey(FillRateSheet.rateKey), '380');
    await tapVisible(tester, find.byKey(FillRateSheet.gstKey));
    await tapVisible(tester, find.byKey(FillRateSheet.saveKey));

    expect(find.byKey(PendingScreen.rowKey('k1')), findsNothing);
    expect(badgeText(tester), '3');
    final row = (await app.db.query('quotations', where: 'id = ?', whereArgs: ['k1'])).single;
    expect(row['log_date'], '2026-12-24');
    expect(row['rate_paise'], 38000);
    expect(row['vendor_id'], 'v');
    expect(row['gst_included'], 1);
    expect(row['rate_filled_at'], DateTime(2026, 12, 26, 17, 30).millisecondsSinceEpoch);
    expect(app.lastUsed.gstIncluded, isTrue);
  });

  testWidgets('incl. GST on the fill-in sheet starts at its last-used value', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: sitesWithPending, prefsValues: {'last_gst_included': true});
    await tester.tap(navTab(app.l10n.navPending));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(PendingScreen.rowKey('k1')));
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(find.byKey(FillRateSheet.gstKey)).value, isTrue);
  });

  testWidgets('the fill-in sheet picks up the vendor already on the quotation and needs a rate', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: sitesWithPending);
    await tester.tap(navTab(app.l10n.navPending));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(PendingScreen.rowKey('b1')));
    await tester.pumpAndSettle();

    expect(tester.widget<ChoiceChip>(find.byKey(FillRateSheet.vendorChipKey('v'))).selected, isTrue);
    await tapVisible(tester, find.byKey(FillRateSheet.saveKey));
    expect(find.text(app.l10n.rateRequired), findsOneWidget);
    expect((await app.db.query('quotations', where: 'id = ?', whereArgs: ['b1'])).single['rate_paise'], isNull);
  });

  testWidgets('a quotation skipped on the day page shows up in Pending and the badge', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: (db) => insertSite(db, 's', 'Kothrud'));
    await tester.tap(find.byKey(DayPage.addButtonKey));
    await tester.pumpAndSettle();
    await tester.tap(find.text(app.l10n.addQuotation));
    await tester.pumpAndSettle();
    await tester.tap(find.text(app.l10n.materialQuotationType));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cement'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(QuotationForm.quantityKey), '200');
    await tapVisible(tester, find.byKey(QuotationForm.skipKey));

    expect(badgeText(tester), '1');
    await tester.tap(navTab(app.l10n.navPending));
    await tester.pumpAndSettle();
    expect(find.byKey(PendingScreen.groupKey('Kothrud')), findsOneWidget);
    expect(find.byKey(HomeTab.pending.screenKey), findsOneWidget);
  });
}
