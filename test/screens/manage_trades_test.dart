import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/widgets/pick_list_form.dart';

import '../helpers/app_harness.dart';
import '../helpers/manage_helpers.dart';

const seededTrades = ['Mason', 'Helper', 'Carpenter', 'Plumber', 'Electrician', 'Painter', 'Bar bender'];

void main() {
  setUpAll(sqfliteFfiInit);

  Future<AppHarness> openTrades(WidgetTester tester, {Future<void> Function(Database)? seed}) =>
      openManageList(tester, (app) => app.l10n.manageTrades, seed: seed);

  testWidgets('lists the seven built-in trades in order', (tester) async {
    await openTrades(tester);
    expect(activeNames(tester), seededTrades);
  });

  testWidgets('adds a trade at the end', (tester) async {
    final app = await openTrades(tester);
    await tapText(tester, app.l10n.addTrade);
    await tester.enterText(find.byKey(PickListForm.nameFieldKey), 'Tiler');
    await tapText(tester, app.l10n.save);
    expect(activeNames(tester), [...seededTrades, 'Tiler']);
  });

  testWidgets('a duplicate trade name is shown as an error and not saved', (tester) async {
    final app = await openTrades(tester);
    await tapText(tester, app.l10n.addTrade);
    await tester.enterText(find.byKey(PickListForm.nameFieldKey), ' bar  BENDER ');
    await tapText(tester, app.l10n.save);
    expect(find.text(app.l10n.tradeNameTaken('bar BENDER')), findsOneWidget);
    expect(find.byType(PickListForm), findsOneWidget);
  });

  testWidgets('renames a built-in trade', (tester) async {
    final app = await openTrades(tester);
    await tapText(tester, 'Helper');
    await tester.enterText(find.byKey(PickListForm.nameFieldKey), 'Labourer');
    await tapText(tester, app.l10n.save);
    expect(activeNames(tester)[1], 'Labourer');
  });

  testWidgets('archives a trade and unarchives it', (tester) async {
    final app = await openTrades(tester);
    await tapText(tester, 'Painter');
    await tapText(tester, app.l10n.archive);
    expect(activeNames(tester), isNot(contains('Painter')));

    await tapText(tester, app.l10n.archivedGroup(1));
    await tapText(tester, app.l10n.unarchive);
    expect(activeNames(tester), seededTrades);
  });

  testWidgets('an unused built-in trade is deleted after confirming', (tester) async {
    final app = await openTrades(tester);
    await tapText(tester, 'Painter');
    await tapText(tester, app.l10n.delete);
    await tapInDialog(tester, app.l10n.delete);
    expect(activeNames(tester), isNot(contains('Painter')));
    expect(await app.db.query('trades', where: "name = 'Painter'"), isEmpty);
  });

  testWidgets('a trade with labour counts offers archive instead of delete', (tester) async {
    final app = await openTrades(tester, seed: (db) async {
      await insertSite(db, 's', 'Kothrud');
      await insertLabour(db, 'l1', siteId: 's', tradeId: await idByName(db, 'trades', 'Mason'));
    });
    await tapText(tester, 'Mason');
    await tapText(tester, app.l10n.delete);
    expect(find.text(app.l10n.itemInUseTitle('Mason')), findsOneWidget);
    await tapInDialog(tester, app.l10n.archive);
    expect(activeNames(tester), seededTrades.skip(1));
    expect(find.text(app.l10n.archivedGroup(1)), findsOneWidget);
  });

  testWidgets('a trade a contractor uses offers archive instead of delete', (tester) async {
    final app = await openTrades(tester, seed: (db) async {
      await insertContractor(db, 'c1', 'Ramesh', tradeId: await idByName(db, 'trades', 'Plumber'));
    });
    await tapText(tester, 'Plumber');
    await tapText(tester, app.l10n.delete);
    expect(find.text(app.l10n.itemInUseTitle('Plumber')), findsOneWidget);
  });

  testWidgets('dragging a trade reorders and the order is saved', (tester) async {
    final app = await openTrades(tester);
    await dragRows(tester, await idByName(app.db, 'trades', 'Bar bender'), -6.5);
    expect(activeNames(tester).first, 'Bar bender');
    final stored = await app.db.query('trades', orderBy: 'sort_order');
    expect(stored.first['name'], 'Bar bender');
  });
}
