import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/screens/day_page.dart';
import 'package:trackit/screens/site_form.dart';
import 'package:trackit/widgets/manage_list.dart';

import '../helpers/app_harness.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  Future<void> threeSites(Database db) async {
    await insertSite(db, 'a', 'Kothrud', sortOrder: 0);
    await insertSite(db, 'b', 'Baner', sortOrder: 1);
    await insertSite(db, 'c', 'Wakad', sortOrder: 2);
  }

  /// Pumps the app and opens Manage > Sites.
  Future<AppHarness> openSites(WidgetTester tester, {Future<void> Function(Database)? seed}) async {
    final app = await pumpApp(tester, seed: seed ?? threeSites);
    await tester.tap(find.descendant(
        of: find.byType(NavigationBar), matching: find.text(app.l10n.navManage)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(app.l10n.manageSites));
    await tester.pumpAndSettle();
    return app;
  }

  List<String> activeNames(WidgetTester tester) {
    final rows = find.descendant(of: find.byKey(ManageList.activeListKey), matching: find.byType(ListTile));
    return [
      for (final tile in tester.widgetList<ListTile>(rows)) (tile.title! as Text).data!,
    ];
  }

  Future<void> save(WidgetTester tester, AppHarness app) async {
    await tester.tap(find.text(app.l10n.save));
    await tester.pumpAndSettle();
  }

  testWidgets('lists active sites in order', (tester) async {
    await openSites(tester);
    expect(activeNames(tester), ['Kothrud', 'Baner', 'Wakad']);
  });

  testWidgets('adds a site at the end', (tester) async {
    final app = await openSites(tester);
    await tester.tap(find.text(app.l10n.addSite));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(SiteForm.nameFieldKey), 'Hinjewadi');
    await save(tester, app);
    expect(activeNames(tester), ['Kothrud', 'Baner', 'Wakad', 'Hinjewadi']);
  });

  testWidgets('a duplicate name is shown as an error and not saved', (tester) async {
    final app = await openSites(tester);
    await tester.tap(find.text(app.l10n.addSite));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(SiteForm.nameFieldKey), '  kothrud ');
    await save(tester, app);
    expect(find.text(app.l10n.siteNameTaken('kothrud')), findsOneWidget);
    expect(find.byType(SiteForm), findsOneWidget);
  });

  testWidgets('renaming shows the new name on the day page too', (tester) async {
    final app = await openSites(tester);
    await tester.tap(find.text('Kothrud'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(SiteForm.nameFieldKey), 'Kothrud Phase 2');
    await save(tester, app);
    expect(activeNames(tester).first, 'Kothrud Phase 2');

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
        of: find.byType(NavigationBar), matching: find.text(app.l10n.navLog)));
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
      await db.insert('work_notes', {
        'id': 'w1', 'site_id': 'c', 'log_date': '2026-12-20', 'body': 'Plinth done',
        'created_at': 0, 'updated_at': 0,
      });
    });
    await tester.tap(find.text('Wakad'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(app.l10n.delete));
    await tester.pumpAndSettle();
    expect(find.text(app.l10n.siteInUseTitle), findsOneWidget);

    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text(app.l10n.archive)));
    await tester.pumpAndSettle();
    expect(activeNames(tester), ['Kothrud', 'Baner']);
    expect(find.text(app.l10n.archivedGroup(1)), findsOneWidget);
  });

  /// Drags site [id]'s handle by [rows] row heights (negative = up).
  Future<void> dragRows(WidgetTester tester, String id, double rows) async {
    final handle = find.byKey(ManageList.dragHandleKey(id));
    final gesture = await tester.startGesture(tester.getCenter(handle));
    await tester.pump(const Duration(milliseconds: 16));
    final rowHeight = tester.getSize(find.byKey(ManageList.rowKey(id))).height;
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(Offset(0, rowHeight * rows / 10));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pumpAndSettle();
  }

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
