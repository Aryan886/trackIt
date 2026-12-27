import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/screens/contractors_screen.dart';
import 'package:trackit/widgets/pick_list_form.dart';

import '../helpers/app_harness.dart';
import '../helpers/manage_helpers.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  Future<void> twoContractors(Database db) async {
    await insertContractor(db, 'c1', 'Ramesh Patil',
        tradeId: await idByName(db, 'trades', 'Mason'), phone: '98220 11111', sortOrder: 0);
    await insertContractor(db, 'c2', 'Sunil', sortOrder: 1);
  }

  Future<AppHarness> openContractors(WidgetTester tester, {Future<void> Function(Database)? seed}) =>
      openManageList(tester, (app) => app.l10n.manageContractors, seed: seed ?? twoContractors);

  /// Opens the trade picker and picks [label].
  Future<void> pickTrade(WidgetTester tester, String label) async {
    await tester.tap(find.byKey(ContractorEditScreen.tradeFieldKey));
    await tester.pumpAndSettle();
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  testWidgets('a fresh install has no contractors', (tester) async {
    final app = await openContractors(tester, seed: (_) async {});
    expect(find.text(app.l10n.contractorsEmpty), findsOneWidget);
  });

  testWidgets('lists contractors with their trade and phone', (tester) async {
    final app = await openContractors(tester);
    expect(activeNames(tester), ['Ramesh Patil', 'Sunil']);
    expect(subtitleOf(tester, 'Ramesh Patil'), app.l10n.contractorSummary('Mason', '98220 11111'));
    expect(subtitleOf(tester, 'Sunil'), isNull);
  });

  testWidgets('adds a contractor with a trade from the trade list', (tester) async {
    final app = await openContractors(tester);
    await tapText(tester, app.l10n.addContractor);
    await tester.enterText(find.byKey(PickListForm.nameFieldKey), 'Vijay Electricals');
    await pickTrade(tester, 'Electrician');
    await tapText(tester, app.l10n.save);
    expect(activeNames(tester).last, 'Vijay Electricals');
    expect(subtitleOf(tester, 'Vijay Electricals'), 'Electrician');
    final stored = await rowByName(app.db, 'contractors', 'Vijay Electricals');
    expect(stored['trade_id'], await idByName(app.db, 'trades', 'Electrician'));
  });

  testWidgets("changes a contractor's trade and can clear it", (tester) async {
    final app = await openContractors(tester);
    await tapText(tester, 'Ramesh Patil');
    await pickTrade(tester, 'Carpenter');
    await tapText(tester, app.l10n.save);
    expect(subtitleOf(tester, 'Ramesh Patil'), app.l10n.contractorSummary('Carpenter', '98220 11111'));

    await tapText(tester, 'Ramesh Patil');
    await pickTrade(tester, app.l10n.noTrade);
    await tapText(tester, app.l10n.save);
    expect(subtitleOf(tester, 'Ramesh Patil'), '98220 11111');
  });

  testWidgets('the trade picker leaves out archived trades', (tester) async {
    final app = await openContractors(tester, seed: (db) async {
      await twoContractors(db);
      await db.update('trades', {'archived': 1}, where: "name = 'Painter'");
    });
    await tapText(tester, app.l10n.addContractor);
    await tester.tap(find.byKey(ContractorEditScreen.tradeFieldKey));
    await tester.pumpAndSettle();
    expect(find.text('Painter'), findsNothing);
    expect(find.text('Plumber'), findsWidgets);
  });

  testWidgets('a contractor keeps its archived trade', (tester) async {
    final app = await openContractors(tester, seed: (db) async {
      await twoContractors(db);
      await db.update('trades', {'archived': 1}, where: "name = 'Mason'");
    });
    expect(subtitleOf(tester, 'Ramesh Patil'), app.l10n.contractorSummary('Mason', '98220 11111'));
    await tapText(tester, 'Ramesh Patil');
    await tapText(tester, app.l10n.save);
    final stored = await rowByName(app.db, 'contractors', 'Ramesh Patil');
    expect(stored['trade_id'], await idByName(app.db, 'trades', 'Mason'));
  });

  testWidgets("renaming a trade shows on its contractors", (tester) async {
    final app = await openContractors(tester);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tapText(tester, app.l10n.manageTrades);
    await tapText(tester, 'Mason');
    await tester.enterText(find.byKey(PickListForm.nameFieldKey), 'Mistri');
    await tapText(tester, app.l10n.save);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tapText(tester, app.l10n.manageContractors);
    expect(subtitleOf(tester, 'Ramesh Patil'), app.l10n.contractorSummary('Mistri', '98220 11111'));
  });

  testWidgets('a duplicate contractor name is shown as an error', (tester) async {
    final app = await openContractors(tester);
    await tapText(tester, app.l10n.addContractor);
    await tester.enterText(find.byKey(PickListForm.nameFieldKey), 'SUNIL');
    await tapText(tester, app.l10n.save);
    expect(find.text(app.l10n.contractorNameTaken('SUNIL')), findsOneWidget);
  });

  testWidgets('a contractor with a payment offers archive instead of delete', (tester) async {
    final app = await openContractors(tester, seed: (db) async {
      await twoContractors(db);
      await insertSite(db, 's', 'Kothrud');
      await insertPayment(db, 'p1', siteId: 's');
      await db.update('payments', {'payee_type': 'contractor', 'contractor_id': 'c2', 'payee_name': null});
    });
    await tapText(tester, 'Sunil');
    await tapText(tester, app.l10n.delete);
    expect(find.text(app.l10n.itemInUseTitle('Sunil')), findsOneWidget);
    await tapInDialog(tester, app.l10n.archive);
    expect(activeNames(tester), ['Ramesh Patil']);
  });

  testWidgets('an unused contractor is deleted', (tester) async {
    final app = await openContractors(tester);
    await tapText(tester, 'Sunil');
    await tapText(tester, app.l10n.delete);
    await tapInDialog(tester, app.l10n.delete);
    expect(activeNames(tester), ['Ramesh Patil']);
  });

  testWidgets('dragging a contractor reorders and the order is saved', (tester) async {
    final app = await openContractors(tester);
    await dragRows(tester, 'c2', -1.5);
    expect(activeNames(tester), ['Sunil', 'Ramesh Patil']);
    final stored = await app.db.query('contractors', orderBy: 'sort_order');
    expect(stored.map((r) => r['name']), ['Sunil', 'Ramesh Patil']);
  });
}
