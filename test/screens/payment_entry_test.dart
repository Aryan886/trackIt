import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_sharing_intent/model/sharing_file.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/models/entry_enums.dart';
import 'package:trackit/models/entry_kind.dart';
import 'package:trackit/models/payee.dart';
import 'package:trackit/screens/day_page.dart';
import 'package:trackit/screens/payment_form.dart';
import 'package:trackit/screens/payment_screen.dart';
import 'package:trackit/widgets/day_section.dart';
import 'package:trackit/widgets/payment_rows.dart';

import 'package:trackit/widgets/entry_view_sheet.dart';

import '../helpers/app_harness.dart';
import '../helpers/manage_helpers.dart';

Future<void> siteAndPayees(Database db) async {
  await insertSite(db, 's', 'Kothrud');
  await insertContractor(db, 'c', 'Ramesh Patil');
  await insertVendor(db, 'v', 'Shree Traders');
}

Future<void> openPaymentSheet(WidgetTester tester, AppHarness app) async {
  await tester.tap(find.byKey(DayPage.addButtonKey));
  await tester.pumpAndSettle();
  await tester.tap(find.text(app.l10n.addPayment));
  await tester.pumpAndSettle();
}

/// Fills the sheet and taps Save.
Future<void> savePayment(WidgetTester tester, {required String payee, required String amount, PaymentMode? mode}) async {
  await tester.enterText(find.byKey(PaymentForm.payeeKey), payee);
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(PaymentForm.amountKey), amount);
  if (mode != null) await tapVisible(tester, find.byKey(PaymentForm.modeChipKey(mode)));
  await tapVisible(tester, find.byKey(PaymentForm.saveKey));
}

Future<List<Map<String, Object?>>> payments(Database db) => db.query('payments', orderBy: 'created_at, rowid');

Finder paymentsHeader() => find.byKey(DaySection.headerKey(EntryKind.payments));

bool modeSelected(WidgetTester tester, PaymentMode mode) =>
    tester.widget<ChoiceChip>(find.byKey(PaymentForm.modeChipKey(mode))).selected;

void main() {
  setUpAll(sqfliteFfiInit);

  void mockReceipt(String status) {
    const channel = MethodChannel('trackit/receipt');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (_) async =>
        ['₹1,23,456.70', '26 Dec 2026', status, 'UPI transaction ID', '001234567890']);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  }

  testWidgets('sharing a screenshot suggests INR, waits for save and keeps proof', (tester) async {
    phoneScreen(tester);
    mockReceipt('Completed');
    final app = await pumpApp(tester, seed: siteAndPayees, shares: Stream.value([
      SharedFile(value: 'receipt.png', type: SharedMediaType.IMAGE),
    ]));
    await tester.tap(find.byKey(const ValueKey('share-payment')));
    await tester.pumpAndSettle();
    expect(find.text('123456.70'), findsOneWidget);
    expect(find.text('001234567890'), findsOneWidget);
    expect(modeSelected(tester, PaymentMode.upi), isTrue);
    expect(await payments(app.db), isEmpty);
    await tester.enterText(find.byKey(PaymentForm.payeeKey), 'Tea stall');
    await tapVisible(tester, find.byKey(PaymentForm.saveKey));
    expect((await payments(app.db)).single['amount_paise'], 12345670);
    expect((await app.db.query('attachments')).single['owner_type'], 'payment');
    expect(find.textContaining('₹1,23,456.70'), findsWidgets);
  });

  testWidgets('gallery conflict keeps manual amount and pending requires override', (tester) async {
    phoneScreen(tester);
    mockReceipt('Pending');
    final app = await pumpApp(tester, seed: siteAndPayees);
    await openPaymentSheet(tester, app);
    await tester.enterText(find.byKey(PaymentForm.amountKey), '500');
    await tester.ensureVisible(find.text(app.l10n.scanPayment));
    await tester.tap(find.text(app.l10n.scanPayment));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text(app.l10n.receiptCurrent));
    await tester.pumpAndSettle();
    expect(find.text('500'), findsOneWidget);
    await tester.enterText(find.byKey(PaymentForm.payeeKey), 'Tea stall');
    await tapVisible(tester, find.byKey(PaymentForm.saveKey));
    expect(await payments(app.db), isEmpty);
    await tapVisible(tester, find.text(app.l10n.saveAnyway));
    expect((await payments(app.db)).single['amount_paise'], 50000);
  });

  testWidgets('a late result cannot overwrite fields after removal', (tester) async {
    phoneScreen(tester);
    const channel = MethodChannel('trackit/receipt');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final result = Completer<List<String>>();
    messenger.setMockMethodCallHandler(channel, (_) => result.future);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final app = await pumpApp(tester, seed: siteAndPayees);
    await openPaymentSheet(tester, app);
    await tester.tap(find.text(app.l10n.scanPayment));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byTooltip(app.l10n.removePhoto));
    await tester.pump();
    result.complete(['₹500', 'Completed', 'UPI transaction ID', '001234567890']);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byKey(PaymentForm.amountKey)).controller!.text, isEmpty);
    expect(find.text('001234567890'), findsNothing);
    expect(await payments(app.db), isEmpty);
  });

  testWidgets('a typed name saves as itself, creates no pick-list item and lists in Payments', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: siteAndPayees);
    await openPaymentSheet(tester, app);

    await tester.enterText(find.byKey(PaymentForm.notesKey), 'For the crew');
    await savePayment(tester, payee: 'Tea stall', amount: '60');

    expect(find.byType(PaymentForm), findsNothing);
    expect(find.descendant(of: paymentsHeader(), matching: find.text('1')), findsOneWidget);
    expect(find.text(app.l10n.paymentRowTitle('Tea stall', '₹60.00')), findsOneWidget);
    expect(find.textContaining('For the crew'), findsOneWidget);
    final row = (await payments(app.db)).single;
    expect(row, allOf(containsPair('payee_type', 'other'), containsPair('payee_name', 'Tea stall'), containsPair('amount_paise', 6000)));
    expect(await app.db.query('contractors'), hasLength(1));
    expect(await app.db.query('vendors'), hasLength(1));
  });

  testWidgets('a picked suggestion saves as that contractor, shown with its kind', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: siteAndPayees);
    await openPaymentSheet(tester, app);

    await tester.enterText(find.byKey(PaymentForm.payeeKey), 'ram');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(PaymentForm.suggestionKey(const ContractorPayee('c'))));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(PaymentForm.amountKey), '5000');
    await tapVisible(tester, find.byKey(PaymentForm.saveKey));

    expect((await payments(app.db)).single, containsPair('contractor_id', 'c'));
    expect(find.text(app.l10n.paymentRowTitle('Ramesh Patil', '₹5,000.00')), findsOneWidget);
    expect(find.textContaining(app.l10n.payeeContractor), findsOneWidget);
  });

  testWidgets('a typed name matching a vendor saves as that vendor', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: siteAndPayees);
    await openPaymentSheet(tester, app);
    await savePayment(tester, payee: ' shree  TRADERS', amount: '1250.50');

    expect((await payments(app.db)).single, allOf(containsPair('payee_type', 'vendor'), containsPair('vendor_id', 'v')));
    expect(find.text(app.l10n.paymentRowTitle('Shree Traders', '₹1,250.50')), findsOneWidget);
  });

  testWidgets('a name matching both a contractor and a vendor asks to pick one', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: (db) async {
      await siteAndPayees(db);
      await insertContractor(db, 'c2', 'Sai Builders', sortOrder: 1);
      await insertVendor(db, 'v2', 'Sai Builders', sortOrder: 1);
    });
    await openPaymentSheet(tester, app);
    await savePayment(tester, payee: 'Sai Builders', amount: '100');

    expect(find.text(app.l10n.payeeAmbiguous), findsOneWidget);
    expect(await payments(app.db), isEmpty);

    await tester.enterText(find.byKey(PaymentForm.payeeKey), 'Sai');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(PaymentForm.suggestionKey(const VendorPayee('v2'))));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(PaymentForm.saveKey));
    expect((await payments(app.db)).single, containsPair('vendor_id', 'v2'));
  });

  testWidgets('a blank payee or an amount that is blank or zero is refused', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: siteAndPayees);
    await openPaymentSheet(tester, app);

    await savePayment(tester, payee: '  ', amount: '0');
    expect(find.text(app.l10n.payeeRequired), findsOneWidget);
    expect(find.text(app.l10n.amountError), findsOneWidget);
    await savePayment(tester, payee: 'Tea stall', amount: '');
    expect(find.text(app.l10n.amountError), findsOneWidget);
    expect(await payments(app.db), isEmpty);
  });

  testWidgets('mode starts on cash, then on the last mode a new payment used', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: siteAndPayees);
    await openPaymentSheet(tester, app);
    expect(modeSelected(tester, PaymentMode.cash), isTrue);
    await savePayment(tester, payee: 'Tea stall', amount: '60', mode: PaymentMode.upi);
    expect((await payments(app.db)).single, containsPair('mode', 'upi'));
    expect(app.lastUsed.paymentMode, PaymentMode.upi);

    await openPaymentSheet(tester, app);
    expect(modeSelected(tester, PaymentMode.upi), isTrue);
  });

  testWidgets('typed names of earlier payments are suggested', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: (db) async {
      await siteAndPayees(db);
      await insertPayment(db, 'p', siteId: 's', date: '2026-12-20');
    });
    await openPaymentSheet(tester, app);

    await tester.enterText(find.byKey(PaymentForm.payeeKey), 'tea');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(PaymentForm.suggestionKey(const NamedPayee('Tea stall'))));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(PaymentForm.amountKey), '40');
    await tapVisible(tester, find.byKey(PaymentForm.saveKey));
    expect(find.text(app.l10n.paymentRowTitle('Tea stall', '₹40.00')), findsOneWidget);
  });

  testWidgets('an earlier typed name that is now a contractor is not suggested, and editing it links', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, openSections: const [EntryKind.payments], seed: (db) async {
      await siteAndPayees(db);
      await insertPayment(db, 'p', siteId: 's', payeeName: 'ramesh patil');
    });
    await tester.tap(find.text(app.l10n.paymentRowTitle('ramesh patil', '₹1.00')));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(EntryViewSheet.editKey));
    await tapVisible(tester, find.byKey(PaymentForm.saveKey));
    expect((await payments(app.db)).single, allOf(containsPair('payee_type', 'contractor'), containsPair('contractor_id', 'c')));

    await app.db.insert('payments', {
      'id': 'q', 'site_id': 's', 'log_date': seedDate, 'payee_type': 'other', 'payee_name': 'ramesh patil',
      'amount_paise': 100, 'mode': 'cash', 'created_at': 1, 'updated_at': 1,
    });
    await openPaymentSheet(tester, app);
    await tester.enterText(find.byKey(PaymentForm.payeeKey), 'ram');
    await tester.pumpAndSettle();
    expect(find.byKey(PaymentForm.suggestionKey(const NamedPayee('ramesh patil'))), findsNothing);
    expect(find.byKey(PaymentForm.suggestionKey(const ContractorPayee('c'))), findsOneWidget);
  });

  testWidgets('a day total shows once the day has two payments', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: siteAndPayees);
    await openPaymentSheet(tester, app);
    await savePayment(tester, payee: 'Tea stall', amount: '60');
    expect(find.byKey(PaymentRows.totalKey), findsNothing);

    await openPaymentSheet(tester, app);
    await savePayment(tester, payee: 'Ramesh Patil', amount: '5000');
    expect(find.descendant(of: find.byKey(PaymentRows.totalKey), matching: find.text('₹5,060.00')), findsOneWidget);
  });

  testWidgets('editing changes the payee kind and amount and leaves the last-used mode alone', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: siteAndPayees);
    await openPaymentSheet(tester, app);
    await savePayment(tester, payee: 'Tea stall', amount: '60');

    await tester.tap(find.text(app.l10n.paymentRowTitle('Tea stall', '₹60.00')));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(EntryViewSheet.editKey));
    expect(find.byType(PaymentScreen), findsOneWidget);
    expect(find.descendant(of: find.byKey(PaymentForm.payeeKey), matching: find.text('Tea stall')), findsOneWidget);
    await savePayment(tester, payee: 'Ramesh Patil', amount: '70', mode: PaymentMode.cheque);

    expect(find.byType(PaymentScreen), findsNothing);
    final row = (await payments(app.db)).single;
    expect(row, allOf(
      containsPair('payee_type', 'contractor'),
      containsPair('contractor_id', 'c'),
      containsPair('payee_name', null),
      containsPair('amount_paise', 7000),
      containsPair('mode', 'cheque'),
    ));
    expect(app.lastUsed.paymentMode, PaymentMode.cash);
    expect(find.text(app.l10n.paymentRowTitle('Ramesh Patil', '₹70.00')), findsOneWidget);
  });

  testWidgets('deleting a payment hides it at once and Undo brings it back', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: siteAndPayees);
    await openPaymentSheet(tester, app);
    await savePayment(tester, payee: 'Tea stall', amount: '60');

    await tester.tap(find.text(app.l10n.paymentRowTitle('Tea stall', '₹60.00')));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(EntryViewSheet.editKey));
    await tester.tap(find.byKey(PaymentScreen.deleteKey));
    await tester.pumpAndSettle();
    expect(find.text(app.l10n.paymentRowTitle('Tea stall', '₹60.00')), findsNothing);
    expect(find.descendant(of: paymentsHeader(), matching: find.text('0')), findsOneWidget);

    await tester.tap(find.text(app.l10n.undo));
    await tester.pumpAndSettle();
    expect(find.text(app.l10n.paymentRowTitle('Tea stall', '₹60.00')), findsOneWidget);
    expect(await payments(app.db), hasLength(1));
  });

  testWidgets('a delete left alone removes the payment once the snackbar closes', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: siteAndPayees);
    await openPaymentSheet(tester, app);
    await savePayment(tester, payee: 'Tea stall', amount: '60');

    await tester.tap(find.text(app.l10n.paymentRowTitle('Tea stall', '₹60.00')));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(EntryViewSheet.editKey));
    await tester.tap(find.byKey(PaymentScreen.deleteKey));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(await payments(app.db), isEmpty);
    expect(find.text(app.l10n.paymentRowTitle('Tea stall', '₹60.00')), findsNothing);
  });
}
