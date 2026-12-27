import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/models/local_date.dart';
import 'package:trackit/screens/home_shell.dart';
import 'package:trackit/screens/overview_screen.dart';
import 'package:trackit/screens/payment_screen.dart';
import 'package:trackit/widgets/payment_rows.dart';

import '../helpers/app_harness.dart';
import '../helpers/manage_helpers.dart';

const today = '2026-12-26';
const lastSunday = '2026-12-20';

/// Kothrud and Baner with a month of entries, Wakad archived, and one
/// payment from last month.
Future<void> monthOfEntries(Database db) async {
  await insertSite(db, 'k', 'Kothrud');
  await insertSite(db, 'b', 'Baner', sortOrder: 1);
  await insertSite(db, 'w', 'Wakad', sortOrder: 2, archived: true);
  await insertContractor(db, 'c', 'Ramesh Patil');
  final cement = await idByName(db, 'materials', 'Cement');

  await insertPayment(db, 'tea', siteId: 'k', date: today, amountPaise: 6000);
  await insertMaterialLog(db, 'got', siteId: 'k', date: today, materialId: cement, quantity: 50, unit: 'bags');
  await insertPayment(db, 'ramesh-k', siteId: 'k', date: lastSunday, contractorId: 'c', amountPaise: 250000);
  await insertLabour(db, 'mason-k', siteId: 'k', date: lastSunday, tradeId: 'Mason', count: 4);
  await insertBill(db, 'bill-k', siteId: 'k', date: lastSunday, amountPaise: 500000);

  await insertPayment(db, 'ramesh-b', siteId: 'b', date: today, contractorId: 'c', amountPaise: 250000);
  await insertMaterialLog(db, 'used', siteId: 'b', date: today, materialId: cement, quantity: 30, unit: 'bags', type: 'used');
  await insertBill(db, 'bill-b', siteId: 'b', date: today);
  await insertLabour(db, 'mason-b', siteId: 'b', date: today, tradeId: 'Mason', count: 3);

  await insertPayment(db, 'november', siteId: 'k', date: '2026-11-30', payeeName: 'Last month');
}

Finder inOverview(Finder finder) => find.descendant(of: find.byKey(HomeTab.overview.screenKey), matching: finder);

Finder inTotals(Finder finder) => find.descendant(of: find.byKey(OverviewScreen.totalsKey), matching: finder);

Future<AppHarness> openOverview(WidgetTester tester, {Future<void> Function(Database db)? seed}) async {
  phoneScreen(tester);
  final app = await pumpApp(tester, seed: seed ?? monthOfEntries);
  await tester.tap(navTab(app.l10n.navOverview));
  await tester.pumpAndSettle();
  return app;
}

/// Opens filter [button] and picks the option labelled [option].
Future<void> pickFilter(WidgetTester tester, Key button, String option) async {
  await tester.tap(find.byKey(button));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(ListTile, option));
  await tester.pumpAndSettle();
}

double top(WidgetTester tester, Finder finder) => tester.getTopLeft(finder).dy;

void main() {
  setUpAll(sqfliteFfiInit);

  testWidgets('opens on this month, all sites and all kinds, newest date first, sites in order', (tester) async {
    final app = await openOverview(tester);

    expect(inOverview(find.text(app.l10n.rangeThisMonth)), findsOneWidget);
    expect(inOverview(find.text(app.l10n.allSites)), findsOneWidget);
    expect(inOverview(find.text(app.l10n.allKinds)), findsOneWidget);

    const day = LocalDate(2026, 12, 26);
    const sunday = LocalDate(2026, 12, 20);
    expect(top(tester, find.byKey(OverviewScreen.dateHeaderKey(day))),
        lessThan(top(tester, find.byKey(OverviewScreen.siteHeaderKey(day, 'k')))));
    expect(top(tester, find.byKey(OverviewScreen.siteHeaderKey(day, 'k'))),
        lessThan(top(tester, find.byKey(OverviewScreen.siteHeaderKey(day, 'b')))));
    await tester.scrollUntilVisible(find.byKey(OverviewScreen.dateHeaderKey(sunday)), 200,
        scrollable: inOverview(find.byType(Scrollable)).last);
    expect(find.byKey(OverviewScreen.dateHeaderKey(sunday)), findsOneWidget);
    expect(find.byKey(OverviewScreen.dateHeaderKey(const LocalDate(2026, 11, 30))), findsNothing);
    expect(find.text(app.l10n.paymentRowTitle('Last month', '₹1.00')), findsNothing);
  });

  testWidgets('totals add up the range per kind, received apart from used', (tester) async {
    final app = await openOverview(tester);
    final l10n = app.l10n;

    expect(inTotals(find.text(l10n.materialTotalLine('Cement', l10n.materialTypeReceived, '50', 'bags'))), findsOneWidget);
    expect(inTotals(find.text(l10n.materialTotalLine('Cement', l10n.materialTypeUsed, '30', 'bags'))), findsOneWidget);
    expect(inTotals(find.text(l10n.labourTotalLine('Mason', 7))), findsOneWidget);
    expect(inTotals(find.text(l10n.billsTotalLine(2, '₹5,000.00'))), findsOneWidget);
    expect(inTotals(find.text(l10n.billsWithoutAmount(1))), findsOneWidget);
    expect(inTotals(find.text(l10n.payeeTotalLine('Ramesh Patil', '₹5,000.00'))), findsOneWidget);
    expect(inTotals(find.text(l10n.payeeTotalLine('Tea stall', '₹60.00'))), findsOneWidget);
    expect(inTotals(find.text(l10n.paymentsTotalLine('₹5,060.00'))), findsOneWidget);
  });

  testWidgets('the totals card collapses and opens again', (tester) async {
    final app = await openOverview(tester);
    final line = inTotals(find.text(app.l10n.labourTotalLine('Mason', 7)));

    await tester.tap(find.text(app.l10n.overviewTotals));
    await tester.pumpAndSettle();
    expect(line, findsNothing);

    await tester.tap(find.text(app.l10n.overviewTotals));
    await tester.pumpAndSettle();
    expect(line, findsOneWidget);
  });

  testWidgets('a site and a kind combine; one site hides the site subheaders', (tester) async {
    final app = await openOverview(tester);

    await pickFilter(tester, OverviewScreen.siteFilterKey, 'Kothrud');
    await pickFilter(tester, OverviewScreen.kindFilterKey, app.l10n.kindPayments);

    expect(find.byKey(PaymentRows.rowKey('tea')), findsOneWidget);
    expect(find.byKey(PaymentRows.rowKey('ramesh-k')), findsOneWidget);
    expect(find.byKey(PaymentRows.rowKey('ramesh-b')), findsNothing);
    expect(find.byKey(OverviewScreen.siteHeaderKey(const LocalDate(2026, 12, 26), 'k')), findsNothing);
    expect(inTotals(find.text(app.l10n.payeeTotalLine('Ramesh Patil', '₹2,500.00'))), findsOneWidget);
    expect(inTotals(find.textContaining('Cement')), findsNothing);
    expect(inTotals(find.textContaining('Mason')), findsNothing);
  });

  testWidgets('Today leaves out the rest of the month', (tester) async {
    final app = await openOverview(tester);

    await pickFilter(tester, OverviewScreen.rangeFilterKey, app.l10n.rangeToday);

    expect(inOverview(find.text(app.l10n.rangeToday)), findsOneWidget);
    expect(find.byKey(OverviewScreen.dateHeaderKey(const LocalDate(2026, 12, 20))), findsNothing);
    expect(inTotals(find.text(app.l10n.labourTotalLine('Mason', 3))), findsOneWidget);
  });

  testWidgets('the site filter lists archived sites tagged after active ones', (tester) async {
    final app = await openOverview(tester);

    await tester.tap(find.byKey(OverviewScreen.siteFilterKey));
    await tester.pumpAndSettle();

    final wakad = find.widgetWithText(ListTile, 'Wakad');
    expect(find.descendant(of: wakad, matching: find.text(app.l10n.archivedTag)), findsOneWidget);
    expect(top(tester, find.widgetWithText(ListTile, 'Baner')), lessThan(top(tester, wakad)));
  });

  testWidgets('nothing matched shows a message and no totals', (tester) async {
    final app = await openOverview(tester, seed: (db) => insertSite(db, 'k', 'Kothrud'));

    expect(inOverview(find.text(app.l10n.overviewEmpty)), findsOneWidget);
    expect(find.byKey(OverviewScreen.totalsKey), findsNothing);
    expect(find.byKey(OverviewScreen.rangeFilterKey), findsOneWidget);
  });

  testWidgets('tapping a payment opens its edit screen; delete hides it from rows and totals until Undo', (tester) async {
    final app = await openOverview(tester);
    final teaTotal = inTotals(find.text(app.l10n.payeeTotalLine('Tea stall', '₹60.00')));

    await tester.tap(find.byKey(PaymentRows.rowKey('tea')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(PaymentScreen.deleteKey));
    await tester.pumpAndSettle();

    expect(find.byKey(PaymentRows.rowKey('tea')), findsNothing);
    expect(teaTotal, findsNothing);
    expect(inTotals(find.text(app.l10n.paymentsTotalLine('₹5,000.00'))), findsOneWidget);

    await tester.tap(find.text(app.l10n.undo));
    await tester.pumpAndSettle();
    expect(find.byKey(PaymentRows.rowKey('tea')), findsOneWidget);
    expect(teaTotal, findsOneWidget);
  });

  testWidgets('kind filter offers every kind', (tester) async {
    final app = await openOverview(tester);
    await tester.tap(find.byKey(OverviewScreen.kindFilterKey));
    await tester.pumpAndSettle();
    for (final label in [app.l10n.allKinds, app.l10n.kindWorkDone, app.l10n.kindLabour, app.l10n.kindMaterials,
        app.l10n.kindQuotations, app.l10n.kindBills, app.l10n.kindPayments]) {
      expect(find.widgetWithText(ListTile, label), findsOneWidget);
    }
  });
}
