import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackit/models/entry_kind.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/screens/add_grid.dart';
import 'package:trackit/screens/day_page.dart';

import 'package:trackit/widgets/entry_view_sheet.dart';

import '../helpers/app_harness.dart';
import '../helpers/manage_helpers.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  testWidgets('Undo restores a note and dismissing the next deletion frees the day', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(
      tester,
      openSections: const [EntryKind.workDone],
      seed: (db) async {
        await insertSite(db, 'a', 'Baner');
        await insertWorkNote(db, 'n', siteId: 'a');
      },
    );
    await tapText(tester, 'Slab cast');
    await tapVisible(tester, find.byKey(EntryViewSheet.editKey));
    await tapVisible(tester, find.byTooltip(app.l10n.delete));
    await tapText(tester, app.l10n.undo);
    await tapText(tester, 'Slab cast');
    await tapVisible(tester, find.byKey(EntryViewSheet.editKey));
    await tapVisible(tester, find.byTooltip(app.l10n.delete));
    await tester.drag(find.byType(SnackBar), const Offset(0, 150));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(DayPage.addButtonKey));
    await tapVisible(
      tester,
      find.descendant(of: find.byType(AddGrid), matching: find.text(app.l10n.addWorkDone)),
    );
    await tester.enterText(find.byType(TextField), 'Replacement');
    await tapVisible(tester, find.text(app.l10n.save));
    expect(find.text('Replacement'), findsOneWidget);
  });

  testWidgets('failed import keeps the photo draft available for retry', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: (db) => insertSite(db, 'a', 'Baner'));
    final labels = app.l10n;
    await tapVisible(tester, find.byKey(DayPage.addButtonKey));
    await tapVisible(
      tester,
      find.descendant(of: find.byType(AddGrid), matching: find.text(labels.addWorkDone)),
    );
    await tapVisible(tester, find.text(labels.addPhoto));
    await tapText(tester, labels.photoGallery);
    app.attachments.failImport = true;
    await tapVisible(tester, find.text(labels.save));
    expect(find.text(labels.saveFailed), findsOneWidget);
    expect(find.byTooltip(labels.removePhoto), findsOneWidget);
    app.attachments.failImport = false;
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text(labels.save));
    expect(find.bySemanticsLabel(RegExp(RegExp.escape(labels.photoCount(1)))), findsOneWidget);
  });

  testWidgets('a photo alone can be saved, edited from the grid and reopened from the day', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, seed: (db) => insertSite(db, 'a', 'Baner'));
    final labels = app.l10n;
    await tapVisible(tester, find.byKey(DayPage.addButtonKey));
    await tapVisible(
      tester,
      find.descendant(of: find.byType(AddGrid), matching: find.text(labels.addWorkDone)),
    );
    await tapVisible(tester, find.text(labels.addPhoto));
    await tapText(tester, labels.photoGallery);
    await tapVisible(tester, find.text(labels.save));
    expect(find.bySemanticsLabel(RegExp(RegExp.escape(labels.photoCount(1)))), findsOneWidget);
    await tapVisible(tester, find.byKey(DayPage.addButtonKey));
    await tapText(tester, labels.editWorkDone);
    expect(find.byTooltip(labels.removePhoto), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Slab cast');
    await tapVisible(tester, find.text(labels.save));
    await tapText(tester, 'Slab cast');
    await tapVisible(tester, find.byKey(EntryViewSheet.editKey));
    await tester.enterText(find.byType(TextField), 'Curing started');
    await tapVisible(tester, find.text(labels.save));
    expect(find.text('Curing started'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(RegExp.escape(labels.photoCount(1)))), findsOneWidget);
  });
}
