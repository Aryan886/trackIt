import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/widgets/manage_list.dart';

import 'app_harness.dart';

/// Pumps the app and opens the Manage list whose row reads [listTitle].
Future<AppHarness> openManageList(
  WidgetTester tester,
  String Function(AppHarness app) listTitle, {
  Future<void> Function(Database db)? seed,
}) async {
  final app = await pumpApp(tester, seed: seed);
  await tester.tap(navTab(app.l10n.navManage));
  await tester.pumpAndSettle();
  await tester.tap(find.text(listTitle(app)));
  await tester.pumpAndSettle();
  return app;
}

Iterable<ListTile> _activeTiles(WidgetTester tester) => tester.widgetList<ListTile>(
    find.descendant(of: find.byKey(ManageList.activeListKey), matching: find.byType(ListTile)));

String _titleOf(ListTile tile) => (tile.title! as Text).data!;

/// The titles of the active rows of the open Manage list, top to bottom.
List<String> activeNames(WidgetTester tester) => _activeTiles(tester).map(_titleOf).toList();

/// The subtitle of the active row titled [name].
String? subtitleOf(WidgetTester tester, String name) =>
    (_activeTiles(tester).firstWhere((tile) => _titleOf(tile) == name).subtitle as Text?)?.data;

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

/// Taps [label] inside the open dialog.
Future<void> tapInDialog(WidgetTester tester, String label) async {
  await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text(label)));
  await tester.pumpAndSettle();
}

/// Drags row [id]'s handle by [rows] row heights (negative = up).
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

/// The row in [table] named [name].
Future<Map<String, Object?>> rowByName(Database db, String table, String name) async =>
    (await db.query(table, where: 'name = ?', whereArgs: [name])).single;

/// The id of the row in [table] named [name].
Future<String> idByName(Database db, String table, String name) async =>
    (await rowByName(db, table, name))['id']! as String;

/// Scrolls [finder] into view, then taps it.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// A common phone screen, so grids and sheets lay out as on a device.
void phoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}
