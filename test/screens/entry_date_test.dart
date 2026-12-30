import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/screens/add_grid.dart';
import 'package:trackit/screens/day_page.dart';
import 'package:trackit/screens/home_shell.dart';
import 'package:trackit/screens/material_entry_form.dart';
import 'package:trackit/screens/payment_form.dart';
import 'package:trackit/screens/quotation_form.dart';
import 'package:trackit/widgets/log_date_picker.dart';

import '../helpers/app_harness.dart';
import '../helpers/manage_helpers.dart';

Future<void> oneSite(Database db) => insertSite(db, 's', 'Kothrud');

const yesterday = '2026-12-25';

Future<void> openAdd(WidgetTester tester, String label) async {
  await tapVisible(tester, find.byKey(DayPage.addButtonKey));
  await tapVisible(tester, find.descendant(of: find.byType(AddGrid), matching: find.text(label)));
}

/// Picks 25 Dec, the day before the test's today, on the open form.
Future<void> pickYesterday(WidgetTester tester) async {
  await tapVisible(tester, find.byKey(LogDateTile.tileKey));
  await tester.tap(find.descendant(of: find.byType(DatePickerDialog), matching: find.text('25')));
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

Finder dateTileShows(String text) =>
    find.descendant(of: find.byKey(LogDateTile.tileKey), matching: find.text(text));

Future<String?> savedDate(Database db, String table) async =>
    (await db.query(table)).single['log_date'] as String?;

void main() {
  setUpAll(sqfliteFfiInit);

  testWidgets('a material saved onto yesterday says so, and View opens Overview on that day', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: oneSite);
    await openAdd(tester, app.l10n.addMaterial);
    await tapVisible(tester, find.text('Cement'));
    expect(dateTileShows('Sat, 26 Dec 2026'), findsOneWidget);
    await pickYesterday(tester);
    await tester.enterText(find.byKey(MaterialEntryForm.quantityKey), '50');
    await tapVisible(tester, find.byKey(MaterialEntryForm.saveKey));

    expect(await savedDate(app.db, 'material_logs'), yesterday);
    expect(find.text(app.l10n.savedToDate('Fri, 25 Dec 2026')), findsOneWidget);
    await tapVisible(tester, find.text(app.l10n.savedToDateView));
    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.selectedIndex, HomeTab.overview.index);
    expect(
      find.descendant(
        of: find.byKey(HomeTab.overview.screenKey),
        matching: find.text(app.l10n.materialRowTitle('Cement', '50', 'bags')),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Save + add another keeps the picked date; a fresh + starts on today', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: oneSite);
    await openAdd(tester, app.l10n.addMaterial);
    await tapVisible(tester, find.text('Cement'));
    await pickYesterday(tester);
    await tester.enterText(find.byKey(MaterialEntryForm.quantityKey), '50');
    await tapVisible(tester, find.byKey(MaterialEntryForm.saveAnotherKey));
    await tapVisible(tester, find.text('Bricks'));
    expect(dateTileShows('Fri, 25 Dec 2026'), findsOneWidget);

    for (var i = 0; i < 2; i++) {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }
    // The snackbars sit over the + button.
    tester.state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger)).clearSnackBars();
    await tester.pumpAndSettle();
    await openAdd(tester, app.l10n.addMaterial);
    await tapVisible(tester, find.text('Bricks'));
    expect(dateTileShows('Sat, 26 Dec 2026'), findsOneWidget);
  });

  testWidgets('a new quotation can be dated', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: oneSite);
    await openAdd(tester, app.l10n.addQuotation);
    await tapVisible(tester, find.text(app.l10n.materialQuotationType));
    await tapVisible(tester, find.text('Cement'));
    await pickYesterday(tester);
    await tester.enterText(find.byKey(QuotationForm.quantityKey), '200');
    await tapVisible(tester, find.byKey(QuotationForm.skipKey));
    expect(await savedDate(app.db, 'quotations'), yesterday);
  });

  testWidgets('a new payment can be dated', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: oneSite);
    await openAdd(tester, app.l10n.addPayment);
    await pickYesterday(tester);
    await tester.enterText(find.byKey(PaymentForm.payeeKey), 'Tea stall');
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(PaymentForm.amountKey), '60');
    await tapVisible(tester, find.byKey(PaymentForm.saveKey));
    expect(await savedDate(app.db, 'payments'), yesterday);
  });

  testWidgets('Labour on another date loads and saves that day\'s counts', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: (db) async {
      await oneSite(db);
      await insertLabour(db, 'l', siteId: 's', tradeId: 'Steel', date: yesterday);
    });
    await openAdd(tester, app.l10n.addLabour);
    bool showsCount(String text) => tester
        .widgetList<TextField>(find.byType(TextField))
        .any((field) => field.controller!.text == text);
    expect(showsCount('3'), isFalse);
    await pickYesterday(tester);
    expect(showsCount('3'), isTrue);

    final steel = find.byWidgetPredicate((w) => w is TextField && w.controller!.text == '3');
    await tester.enterText(steel, '5');
    await tapVisible(tester, find.text(app.l10n.save));
    final rows = await app.db.query('labour_counts');
    expect(rows.single, allOf(containsPair('log_date', yesterday), containsPair('count', 5)));
  });

  testWidgets('a new work note on a day that has one loads that note', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: (db) async {
      await oneSite(db);
      await insertWorkNote(db, 'n', siteId: 's', date: yesterday);
    });
    await openAdd(tester, app.l10n.addWorkDone);
    await tester.enterText(find.byType(TextField), 'Typed first');
    await pickYesterday(tester);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'Slab cast');

    await tester.enterText(find.byType(TextField), 'Slab cast, curing');
    await tapVisible(tester, find.text(app.l10n.save));
    final notes = await app.db.query('work_notes');
    expect(notes.single, allOf(containsPair('log_date', yesterday), containsPair('body', 'Slab cast, curing')));
  });

  testWidgets('a new work note keeps its text on a day without a note', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: oneSite);
    await openAdd(tester, app.l10n.addWorkDone);
    await tester.enterText(find.byType(TextField), 'Plastering');
    await pickYesterday(tester);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'Plastering');
    await tapVisible(tester, find.text(app.l10n.save));
    expect(await savedDate(app.db, 'work_notes'), yesterday);
  });
}
