import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackit/screens/add_grid.dart';
import 'package:trackit/screens/labour_sheet.dart';
import 'package:trackit/screens/day_page.dart';

import '../helpers/app_harness.dart';

void main() {
  testWidgets('enter, validate, reopen and clear day counts', (tester) async {
    final app = await pumpApp(tester, seed: (db) => insertSite(db, 'a', 'Baner'));
    final labels = app.l10n;
    Future<void> tap(Finder finder) async {
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await tap(find.byKey(DayPage.addButtonKey));
    await tap(find.descendant(of: find.byType(AddGrid), matching: find.text(labels.addLabour)));
    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(7));
    await tap(
      find.descendant(of: find.byType(LabourSheet), matching: find.byIcon(Icons.add)).first,
    );
    for (final value in ['-2', '1.5']) {
      await tester.enterText(fields.at(1), value);
      await tap(find.text(labels.save));
      expect(find.text(labels.invalidLabourCount('Helper')), findsOneWidget);
      expect(fields, findsNWidgets(7));
    }
    await tester.enterText(fields.at(1), '6');
    await tap(find.text(labels.save));
    expect(find.text('Mason 1'), findsOneWidget);
    expect(find.text('Helper 6'), findsOneWidget);
    await tap(find.byKey(DayPage.addButtonKey));
    await tap(find.text(labels.editLabour));
    expect(tester.widget<TextField>(fields.at(1)).controller!.text, '6');
    await tap(find.byIcon(Icons.remove).first);
    await tap(find.text(labels.save));
    expect(find.text('Mason 1'), findsNothing);
    expect(find.text('Helper 6'), findsOneWidget);
  });
  testWidgets('move a single trade to another site and merge', (tester) async {
    final app = await pumpApp(
      tester,
      seed: (db) async {
        await insertSite(db, 'a', 'Baner');
        await insertSite(db, 'b', 'Kothrud', sortOrder: 1);
        await insertLabour(db, 'one', siteId: 'a', tradeId: 'Steel');
        await insertLabour(db, 'two', siteId: 'b', tradeId: 'Steel');
      },
    );
    Future<void> tap(Finder finder) async {
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await tap(find.byTooltip(app.l10n.moveLabour('Steel')));
    await tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Baner')));
    await tap(find.text('Kothrud').last);
    await tap(find.text(app.l10n.move));
    expect(find.text('Steel 3'), findsNothing);
    await tap(find.byKey(DayPage.siteSelectorKey));
    await tap(find.text('Kothrud'));
    expect(find.text('Steel 6'), findsOneWidget);
  });
}
