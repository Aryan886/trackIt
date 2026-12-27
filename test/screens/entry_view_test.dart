import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/models/entry_kind.dart';
import 'package:trackit/screens/bill_screen.dart';
import 'package:trackit/screens/home_shell.dart';
import 'package:trackit/screens/labour_sheet.dart';
import 'package:trackit/screens/material_log_screen.dart';
import 'package:trackit/screens/move_labour_dialog.dart';
import 'package:trackit/screens/payment_screen.dart';
import 'package:trackit/screens/quotation_screen.dart';
import 'package:trackit/screens/work_done_screen.dart';
import 'package:trackit/widgets/entry_view_sheet.dart';
import 'package:trackit/widgets/material_rows.dart';
import 'package:trackit/widgets/payment_rows.dart';

import '../helpers/app_harness.dart';
import '../helpers/manage_helpers.dart';

Future<void> siteWithMaterial(Database db) async {
  await insertSite(db, 's', 'Kothrud');
  await insertVendor(db, 'v', 'Shree Traders');
  final cement = await idByName(db, 'materials', 'Cement');
  await insertMaterialLog(db, 'm', siteId: 's', materialId: cement, vendorId: 'v', unit: 'bags');
}

Finder inSheet(Finder finder) => find.descendant(of: find.byType(EntryViewSheet), matching: finder);

void main() {
  setUpAll(sqfliteFfiInit);

  group('Log page', () {
    testWidgets('tapping a material opens it read-only first; Edit opens the editor', (tester) async {
      phoneScreen(tester);
      final app = await pumpApp(tester, openSections: const [EntryKind.materials], seed: siteWithMaterial);
      await tapVisible(tester, find.byKey(MaterialRows.rowKey('m')));

      expect(find.byType(MaterialLogScreen), findsNothing);
      expect(inSheet(find.text(app.l10n.materialRowTitle('Cement', '2', 'bags'))), findsOneWidget);
      expect(inSheet(find.text('Shree Traders')), findsOneWidget);
      expect(inSheet(find.text(app.l10n.materialTypeReceived)), findsOneWidget);

      await tapVisible(tester, find.byKey(EntryViewSheet.editKey));
      expect(find.byType(EntryViewSheet), findsNothing);
      expect(find.byType(MaterialLogScreen), findsOneWidget);
    });

    testWidgets('Delete on the view hides the entry, and Undo brings it back', (tester) async {
      phoneScreen(tester);
      final app = await pumpApp(tester, openSections: const [EntryKind.materials], seed: siteWithMaterial);
      await tapVisible(tester, find.byKey(MaterialRows.rowKey('m')));
      await tapVisible(tester, find.byKey(EntryViewSheet.deleteKey));
      expect(find.byKey(MaterialRows.rowKey('m')), findsNothing);
      await tapVisible(tester, find.text(app.l10n.undo));
      expect(find.byKey(MaterialRows.rowKey('m')), findsOneWidget);
    });

    testWidgets('payments, quotations, bills and work notes open a view first', (tester) async {
      phoneScreen(tester);
      final app = await pumpApp(
        tester,
        openSections: const [EntryKind.workDone, EntryKind.quotations, EntryKind.bills, EntryKind.payments],
        seed: (db) async {
          await insertSite(db, 's', 'Kothrud');
          await insertPayment(db, 'p', siteId: 's');
          await insertQuotation(db, 'q', siteId: 's', materialId: await idByName(db, 'materials', 'Cement'));
          await insertBill(db, 'b', siteId: 's', amountPaise: 500000);
          await insertWorkNote(db, 'n', siteId: 's');
        },
      );
      Future<void> viewThenEdit(Finder row, String sheetText, Type editor) async {
        await tapVisible(tester, row);
        expect(find.byType(editor), findsNothing, reason: '$editor');
        expect(inSheet(find.text(sheetText)), findsWidgets, reason: '$editor');
        await tapVisible(tester, find.byKey(EntryViewSheet.editKey));
        expect(find.byType(editor), findsOneWidget, reason: '$editor');
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      }

      await viewThenEdit(find.text(app.l10n.paymentRowTitle('Tea stall', '₹1.00')),
          app.l10n.paymentRowTitle('Tea stall', '₹1.00'), PaymentScreen);
      await viewThenEdit(find.text(app.l10n.materialRowTitle('Cement', '200', 'bags')),
          app.l10n.ratePending, QuotationScreen);
      await viewThenEdit(find.textContaining('₹5,000.00').first, '₹5,000.00', BillScreen);
      await viewThenEdit(find.text('Slab cast'), 'Slab cast', WorkDoneScreen);
    });

    testWidgets('labour rows have no Move icon and open the day\'s labour, with Move per trade', (tester) async {
      phoneScreen(tester);
      final app = await pumpApp(tester, openSections: const [EntryKind.labour], seed: (db) async {
        await insertSite(db, 's', 'Kothrud');
        await insertLabour(db, 'l1', siteId: 's', tradeId: 'Steel');
        await insertLabour(db, 'l2', siteId: 's', tradeId: 'Tiles', count: 2);
      });
      expect(find.byTooltip(app.l10n.moveLabour('Steel')), findsNothing);

      await tapVisible(tester, find.text(app.l10n.labourCount('Steel', 3)));
      expect(inSheet(find.text(app.l10n.labourCount('Steel', 3))), findsOneWidget);
      expect(inSheet(find.text(app.l10n.labourCount('Tiles', 2))), findsOneWidget);
      expect(find.byType(LabourSheet), findsNothing);

      await tapVisible(tester, inSheet(find.byTooltip(app.l10n.moveLabour('Tiles'))));
      expect(find.byType(MoveLabourDialog), findsOneWidget);
      await tapVisible(tester, find.text(app.l10n.cancel));

      await tapVisible(tester, find.text(app.l10n.labourCount('Steel', 3)));
      await tapVisible(tester, find.byKey(EntryViewSheet.editKey));
      expect(find.byType(LabourSheet), findsOneWidget);
    });
  });

  testWidgets('Overview rows open the same view first', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: (db) async {
      await insertSite(db, 's', 'Kothrud');
      await insertPayment(db, 'p', siteId: 's');
    });
    await tapVisible(tester, navTab(app.l10n.navOverview));
    await tapVisible(tester, find.descendant(
      of: find.descendant(of: find.byKey(HomeTab.overview.screenKey), matching: find.byType(PaymentRows)),
      matching: find.text(app.l10n.paymentRowTitle('Tea stall', '₹1.00')),
    ));
    expect(find.byType(EntryViewSheet), findsOneWidget);
    expect(find.byType(PaymentScreen), findsNothing);
  });
}
