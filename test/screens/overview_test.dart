import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/models/local_date.dart';
import 'package:trackit/screens/bill_screen.dart';
import 'package:trackit/screens/home_shell.dart';
import 'package:trackit/services/export_service.dart';
import 'package:trackit/screens/labour_sheet.dart';
import 'package:trackit/screens/material_log_screen.dart';
import 'package:trackit/screens/overview_screen.dart';
import 'package:trackit/screens/payment_screen.dart';
import 'package:trackit/screens/quotation_screen.dart';
import 'package:trackit/screens/work_done_screen.dart';
import 'package:trackit/utils/money.dart';
import 'package:trackit/widgets/bill_row.dart';
import 'package:trackit/widgets/material_rows.dart';
import 'package:trackit/widgets/payment_rows.dart';
import 'package:trackit/widgets/quotation_rows.dart';

import 'package:trackit/widgets/entry_view_sheet.dart';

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

  await insertWorkNote(db, 'note', siteId: 'k', date: today);
  await insertQuotation(db, 'quote', siteId: 'k', date: today, materialId: cement);

  await insertPayment(db, 'november', siteId: 'k', date: '2026-11-30', payeeName: 'Last month');
}

Finder inOverview(Finder finder) => find.descendant(of: find.byKey(HomeTab.overview.screenKey), matching: finder);

Finder inTotals(Finder finder) => find.descendant(of: find.byKey(OverviewScreen.totalsKey), matching: finder);

/// A phone width, tall enough that the lazily built list shows a month of
/// test entries without scrolling.
void tallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(412, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<AppHarness> openOverview(WidgetTester tester, {Future<void> Function(Database db)? seed}) async {
  tallScreen(tester);
  final app = await pumpApp(tester, seed: seed ?? monthOfEntries);
  await tester.tap(navTab(app.l10n.navOverview));
  await tester.pumpAndSettle();
  return app;
}

/// Scrolls the one-line filter bar to [button] and opens its sheet.
Future<void> openFilter(WidgetTester tester, Key button) async {
  await tester.ensureVisible(find.byKey(button));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(button));
  await tester.pumpAndSettle();
}

/// Opens filter [button] and picks the option labelled [option].
Future<void> pickFilter(WidgetTester tester, Key button, String option) async {
  await openFilter(tester, button);
  await tester.tap(find.widgetWithText(ListTile, option));
  await tester.pumpAndSettle();
}

double top(WidgetTester tester, Finder finder) => tester.getTopLeft(finder).dy;

/// The collapsed totals card's one line.
String summaryText(WidgetTester tester) => tester.widget<Text>(find.byKey(OverviewScreen.totalsSummaryKey)).data!;

/// Expands the totals card, which starts collapsed.
Future<void> openTotals(WidgetTester tester, AppHarness app) async {
  await tester.tap(find.text(app.l10n.overviewTotals));
  await tester.pumpAndSettle();
}

/// The totals card shows [name] with [figure] to its right, in the same row.
void expectTotal(WidgetTester tester, String name, String figure) {
  final nameFinder = inTotals(find.text(name));
  expect(nameFinder, findsOneWidget, reason: name);
  final row = find.ancestor(of: nameFinder, matching: find.byType(Row)).first;
  final figureFinder = find.descendant(of: row, matching: find.text(figure));
  expect(figureFinder, findsOneWidget, reason: '$name: $figure');
  expect(tester.getTopLeft(figureFinder).dy, moreOrLessEquals(tester.getTopLeft(nameFinder).dy, epsilon: 1));
  expect(tester.getCenter(figureFinder).dx, greaterThan(tester.getCenter(nameFinder).dx));
}

class _TestExports implements ExportService {
  final result = ExportResult(File('SiteLog_test.pdf'), 51000000, 2);
  ExportResult? saved;
  ExportResult? shared;

  @override
  Future<ExportResult?> generate(ExportPlan plan, Future<bool> Function(int, int) confirm) async {
    return await confirm(40000, 10000) ? result : null;
  }

  @override
  Future<bool> save(ExportResult report) async {
    saved = report;
    return true;
  }

  @override
  Future<void> share(ExportResult report) async {
    shared = report;
  }
}

void main() {
  testWidgets('Result shows missing files and large report warning alongside both actions', (tester) async {
    tallScreen(tester);
    final exports = _TestExports();
    final app = await pumpApp(tester, seed: monthOfEntries, exports: exports);
    await tester.tap(navTab(app.l10n.navOverview));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(app.l10n.exportTitle));
    await tester.pumpAndSettle();
    await tester.tap(find.text(app.l10n.exportGenerate));
    await tester.pumpAndSettle();
    expect(find.text(app.l10n.exportLow), findsOneWidget);
    await tester.tap(find.text(app.l10n.exportContinue));
    await tester.pumpAndSettle();
    expect(find.text(app.l10n.exportLarge), findsOneWidget);
    expect(find.text(app.l10n.exportMissing(2)), findsOneWidget);
    await tester.tap(find.text(app.l10n.exportShare));
    await tester.pumpAndSettle();
    await tester.tap(find.text(app.l10n.exportSave));
    await tester.pumpAndSettle();
    expect(exports.shared, same(exports.result));
    expect(exports.saved, same(exports.result));
    expect(find.text(app.l10n.exportSaved), findsOneWidget);
  });

  testWidgets('Export keeps the selected site and kind and starts without images', (tester) async {
    final app = await openOverview(tester);
    await pickFilter(tester, OverviewScreen.siteFilterKey, 'Baner');
    await pickFilter(tester, OverviewScreen.kindFilterKey, app.l10n.kindBills);
    await tester.tap(find.byTooltip(app.l10n.exportTitle));
    await tester.pumpAndSettle();
    expect(find.textContaining('Baner'), findsOneWidget);
    expect(find.textContaining(app.l10n.kindBills), findsOneWidget);
    final switches = tester.widgetList<SwitchListTile>(find.byType(SwitchListTile)).toList();
    expect(switches.map((tile) => tile.value), [false, false]);
    expect(switches.last.onChanged, isNull);
    await tester.tap(find.text(app.l10n.exportExcel));
    await tester.pumpAndSettle();
    expect(tester.widgetList<SwitchListTile>(find.byType(SwitchListTile)).every((tile) => tile.onChanged == null), isTrue);
  });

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
    expect(find.text(app.l10n.paymentRowTitle('Last month', formatPaise(100))), findsNothing);
  });

  testWidgets('totals add up the range per kind, received apart from used', (tester) async {
    final app = await openOverview(tester);
    final l10n = app.l10n;
    await openTotals(tester, app);

    expectTotal(tester, l10n.materialTotalName('Cement', l10n.materialTypeReceived), '50 bags');
    expectTotal(tester, l10n.materialTotalName('Cement', l10n.materialTypeUsed), '30 bags');
    expectTotal(tester, 'Mason', l10n.workerDays(7));
    expectTotal(tester, l10n.billCount(2), formatPaise(500000));
    expect(inTotals(find.text(l10n.billsWithoutAmount(1))), findsOneWidget);
    expectTotal(tester, 'Ramesh Patil', formatPaise(500000));
    expectTotal(tester, 'Tea stall', formatPaise(6000));
    expectTotal(tester, l10n.totalPaid, formatPaise(506000));
  });

  testWidgets('the totals card opens collapsed on one summary line and expands to every line', (tester) async {
    final app = await openOverview(tester);
    final l10n = app.l10n;
    final summary = find.byKey(OverviewScreen.totalsSummaryKey);
    final masonLine = inTotals(find.text(l10n.workerDays(7)));

    expect(masonLine, findsNothing);
    final text = summaryText(tester);
    expect(text, contains(l10n.summaryMaterials(1)));
    expect(text, contains(l10n.summaryWorkerDays(7)));
    expect(text, contains(l10n.summaryBilled(formatPaise(500000))));
    expect(text, contains(l10n.summaryPaid(formatPaise(506000))));

    await openTotals(tester, app);
    expect(masonLine, findsOneWidget);
    expect(summary, findsNothing);

    await tester.tap(find.text(l10n.overviewTotals));
    await tester.pumpAndSettle();
    expect(masonLine, findsNothing);
  });

  testWidgets('the summary leaves out kinds the filter hides', (tester) async {
    final app = await openOverview(tester);
    final l10n = app.l10n;
    await pickFilter(tester, OverviewScreen.kindFilterKey, l10n.kindLabour);

    expect(summaryText(tester), l10n.summaryWorkerDays(7));
  });

  testWidgets('a site and a kind combine; one site hides the site subheaders', (tester) async {
    final app = await openOverview(tester);

    await pickFilter(tester, OverviewScreen.siteFilterKey, 'Kothrud');
    await pickFilter(tester, OverviewScreen.kindFilterKey, app.l10n.kindPayments);

    expect(find.byKey(PaymentRows.rowKey('tea')), findsOneWidget);
    expect(find.byKey(PaymentRows.rowKey('ramesh-k')), findsOneWidget);
    expect(find.byKey(PaymentRows.rowKey('ramesh-b')), findsNothing);
    expect(find.byKey(OverviewScreen.siteHeaderKey(const LocalDate(2026, 12, 26), 'k')), findsNothing);
    await openTotals(tester, app);
    expectTotal(tester, 'Ramesh Patil', formatPaise(250000));
    expect(inTotals(find.textContaining('Cement')), findsNothing);
    expect(inTotals(find.textContaining('Mason')), findsNothing);
  });

  testWidgets('Today leaves out the rest of the month', (tester) async {
    final app = await openOverview(tester);

    await pickFilter(tester, OverviewScreen.rangeFilterKey, app.l10n.rangeToday);

    expect(inOverview(find.text(app.l10n.rangeToday)), findsOneWidget);
    expect(find.byKey(OverviewScreen.dateHeaderKey(const LocalDate(2026, 12, 20))), findsNothing);
    expect(summaryText(tester), contains(app.l10n.summaryWorkerDays(3)));
  });

  testWidgets('This week runs Monday to Sunday, so last Sunday is left out', (tester) async {
    final app = await openOverview(tester);

    await pickFilter(tester, OverviewScreen.rangeFilterKey, app.l10n.rangeThisWeek);

    expect(find.byKey(OverviewScreen.dateHeaderKey(const LocalDate(2026, 12, 26))), findsOneWidget);
    expect(find.byKey(OverviewScreen.dateHeaderKey(const LocalDate(2026, 12, 20))), findsNothing);
  });

  testWidgets('the site filter lists archived sites tagged after active ones', (tester) async {
    final app = await openOverview(tester);

    await openFilter(tester, OverviewScreen.siteFilterKey);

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

    await tester.tap(find.byKey(PaymentRows.rowKey('tea')));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(EntryViewSheet.editKey));
    await tester.tap(find.byKey(PaymentScreen.deleteKey));
    await tester.pumpAndSettle();

    expect(find.byKey(PaymentRows.rowKey('tea')), findsNothing);
    expect(summaryText(tester), contains(app.l10n.summaryPaid(formatPaise(500000))));

    await tester.tap(find.text(app.l10n.undo));
    await tester.pumpAndSettle();
    expect(find.byKey(PaymentRows.rowKey('tea')), findsOneWidget);
    expect(summaryText(tester), contains(app.l10n.summaryPaid(formatPaise(506000))));
  });

  testWidgets('a delete left alone never shows the entry again while the Overview reloads', (tester) async {
    final app = await openOverview(tester);

    await tester.tap(find.byKey(PaymentRows.rowKey('tea')));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(EntryViewSheet.editKey));
    await tester.tap(find.byKey(PaymentScreen.deleteKey));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 10));
    for (var frame = 0; frame < 20; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.byKey(PaymentRows.rowKey('tea')), findsNothing, reason: 'frame $frame');
    }
    await tester.pumpAndSettle();
    expect(find.byKey(PaymentRows.rowKey('tea')), findsNothing);
    expect(await app.db.query('payments', where: 'id = ?', whereArgs: ['tea']), isEmpty);
  });

  testWidgets('every kind opens the same edit screen as the day page', (tester) async {
    final app = await openOverview(tester);
    final rows = <Finder, Type>{
      find.text('Slab cast'): WorkDoneScreen,
      find.text(app.l10n.labourCount('Mason', 3)): LabourSheet,
      find.byKey(MaterialRows.rowKey('got')): MaterialLogScreen,
      find.byKey(QuotationRows.rowKey('quote')): QuotationScreen,
      find.byType(BillRow).first: BillScreen,
      find.byKey(PaymentRows.rowKey('tea')): PaymentScreen,
    };
    for (final MapEntry(key: row, value: screen) in rows.entries) {
      await tester.scrollUntilVisible(row, 100, scrollable: inOverview(find.byType(Scrollable)).last);
      await tester.tap(row);
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(EntryViewSheet.editKey));
      expect(find.byType(screen), findsOneWidget, reason: '$screen');
      if (screen == LabourSheet) {
        Navigator.of(tester.element(find.byType(LabourSheet))).pop();
      } else {
        await tester.pageBack();
      }
      await tester.pumpAndSettle();
    }
  });

  testWidgets('labour is one line of chips with no Move icon; its sheet still moves a trade', (tester) async {
    final app = await openOverview(tester, seed: (db) async {
      await monthOfEntries(db);
      await insertLabour(db, 'helper-b', siteId: 'b', date: today, tradeId: 'Helper', count: 2);
    });
    final mason = find.text(app.l10n.labourCount('Mason', 3));
    final helper = find.text(app.l10n.labourCount('Helper', 2));

    expect(top(tester, mason), top(tester, helper));
    expect(find.byTooltip(app.l10n.moveLabour('Mason')), findsNothing);

    await tester.tap(helper);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(app.l10n.moveLabour('Helper')));
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byType(AlertDialog), matching: find.text(app.l10n.move)), findsOneWidget);
  });

  testWidgets('labour saved from the Overview updates its totals', (tester) async {
    final app = await openOverview(tester);
    await pickFilter(tester, OverviewScreen.rangeFilterKey, app.l10n.rangeToday);

    await tester.tap(find.text(app.l10n.labourCount('Mason', 3)));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(EntryViewSheet.editKey));
    await tester.enterText(find.widgetWithText(TextField, '3'), '5');
    await tester.tap(find.text(app.l10n.save));
    await tester.pumpAndSettle();

    expect(summaryText(tester), contains(app.l10n.summaryWorkerDays(5)));
  });

  testWidgets('kind filter offers every kind', (tester) async {
    final app = await openOverview(tester);
    await openFilter(tester, OverviewScreen.kindFilterKey);
    for (final label in [app.l10n.allKinds, app.l10n.kindWorkDone, app.l10n.kindLabour, app.l10n.kindMaterials,
        app.l10n.kindQuotations, app.l10n.kindBills, app.l10n.kindPayments]) {
      expect(find.widgetWithText(ListTile, label), findsOneWidget);
    }
  });
}
