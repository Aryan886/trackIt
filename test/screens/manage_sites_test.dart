import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/screens/day_page.dart';
import 'package:trackit/screens/site_form.dart';
import 'package:trackit/widgets/pick_list_form.dart';

import '../helpers/app_harness.dart';
import '../helpers/manage_helpers.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  Future<void> threeSites(Database db) async {
    await insertSite(db, 'a', 'Kothrud', sortOrder: 0);
    await insertSite(db, 'b', 'Baner', sortOrder: 1);
    await insertSite(db, 'c', 'Wakad', sortOrder: 2);
  }

  Future<AppHarness> openSites(WidgetTester tester, {Future<void> Function(Database)? seed}) =>
      openManageList(tester, (app) => app.l10n.manageSites, seed: seed ?? threeSites);

  Future<void> save(WidgetTester tester, AppHarness app) => tapText(tester, app.l10n.save);

  testWidgets('lists active sites in order', (tester) async {
    await openSites(tester);
    expect(activeNames(tester), ['Kothrud', 'Baner', 'Wakad']);
  });

  testWidgets('adds a site at the end', (tester) async {
    final app = await openSites(tester);
    await tester.tap(find.text(app.l10n.addSite));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(PickListForm.nameFieldKey), 'Hinjewadi');
    await save(tester, app);
    expect(activeNames(tester), ['Kothrud', 'Baner', 'Wakad', 'Hinjewadi']);
  });

  testWidgets('a duplicate name is shown as an error and not saved', (tester) async {
    final app = await openSites(tester);
    await tester.tap(find.text(app.l10n.addSite));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(PickListForm.nameFieldKey), '  kothrud ');
    await save(tester, app);
    expect(find.text(app.l10n.siteNameTaken('kothrud')), findsOneWidget);
    expect(find.byType(SiteForm), findsOneWidget);
  });

  testWidgets('renaming shows the new name on the day page too', (tester) async {
    final app = await openSites(tester);
    await tester.tap(find.text('Kothrud'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(PickListForm.nameFieldKey), 'Kothrud Phase 2');
    await save(tester, app);
    expect(activeNames(tester).first, 'Kothrud Phase 2');

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(navTab(app.l10n.navLog));
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byKey(DayPage.siteSelectorKey), matching: find.text('Kothrud Phase 2')),
        findsOneWidget);
  });

  testWidgets('archiving moves a site to the Archived group; unarchive brings it back', (tester) async {
    final app = await openSites(tester);
    await tester.tap(find.text('Baner'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(app.l10n.archive));
    await tester.pumpAndSettle();

    expect(activeNames(tester), ['Kothrud', 'Wakad']);
    expect(find.text(app.l10n.archivedGroup(1)), findsOneWidget);
    // The group starts collapsed.
    expect(find.text('Baner'), findsNothing);

    await tester.tap(find.text(app.l10n.archivedGroup(1)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(app.l10n.unarchive));
    await tester.pumpAndSettle();
    expect(activeNames(tester), ['Kothrud', 'Baner', 'Wakad']);
  });

  testWidgets('an unused site is deleted after confirming', (tester) async {
    final app = await openSites(tester);
    await tester.tap(find.text('Wakad'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(app.l10n.delete));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text(app.l10n.delete)));
    await tester.pumpAndSettle();
    expect(activeNames(tester), ['Kothrud', 'Baner']);
  });

  testWidgets('a site with entries offers archive instead of delete', (tester) async {
    final app = await openSites(tester, seed: (db) async {
      await threeSites(db);
      await insertWorkNote(db, 'w1', siteId: 'c', date: '2026-12-20');
    });
    await tester.tap(find.text('Wakad'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(app.l10n.delete));
    await tester.pumpAndSettle();
    expect(find.text(app.l10n.itemInUseTitle("Wakad")), findsOneWidget);

    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text(app.l10n.archive)));
    await tester.pumpAndSettle();
    expect(activeNames(tester), ['Kothrud', 'Baner']);
    expect(find.text(app.l10n.archivedGroup(1)), findsOneWidget);
  });

  testWidgets('dragging a row down moves it below the next one', (tester) async {
    await openSites(tester);
    await dragRows(tester, 'a', 1.0);
    expect(activeNames(tester), ['Baner', 'Kothrud', 'Wakad']);
  });

  testWidgets('dragging a handle reorders and the order is saved', (tester) async {
    final app = await openSites(tester);
    await dragRows(tester, 'c', -2.5);

    expect(activeNames(tester), ['Wakad', 'Kothrud', 'Baner']);
    final stored = await app.db.query('sites', orderBy: 'sort_order');
    expect(stored.map((r) => r['name']), ['Wakad', 'Kothrud', 'Baner']);
  });
}
