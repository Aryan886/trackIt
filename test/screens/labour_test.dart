import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackit/data/day_state.dart';
import 'package:trackit/screens/add_grid.dart';
import 'package:trackit/screens/day_page.dart';
import 'package:trackit/screens/labour_sheet.dart';

import '../helpers/app_harness.dart';

Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('enter, validate, reopen and clear day counts', (tester) async {
    final app = await pumpApp(tester, seed: (db) => insertSite(db, 'a', 'Baner'));
    final labels = app.l10n;

    await tapAndSettle(tester, find.byKey(DayPage.addButtonKey));
    await tapAndSettle(
      tester,
      find.descendant(of: find.byType(AddGrid), matching: find.text(labels.addLabour)),
    );
    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(7));
    await tapAndSettle(
      tester,
      find.descendant(of: find.byType(LabourSheet), matching: find.byIcon(Icons.add)).first,
    );
    for (final value in ['-2', '1.5']) {
      await tester.enterText(fields.at(1), value);
      await tapAndSettle(tester, find.text(labels.save));
      expect(find.text(labels.invalidLabourCount('Helper')), findsOneWidget);
      expect(fields, findsNWidgets(7));
    }
    await tester.enterText(fields.at(1), '6');
    await tapAndSettle(tester, find.text(labels.save));
    expect(find.text(app.l10n.labourCount('Mason', 1)), findsOneWidget);
    expect(find.text(app.l10n.labourCount('Helper', 6)), findsOneWidget);
    await tapAndSettle(tester, find.byKey(DayPage.addButtonKey));
    await tapAndSettle(tester, find.text(labels.editLabour));
    expect(tester.widget<TextField>(fields.at(1)).controller!.text, '6');
    await tester.enterText(fields.at(1), '8');
    await tapAndSettle(tester, find.byIcon(Icons.remove).first);
    await tapAndSettle(tester, find.text(labels.save));
    expect(find.text(app.l10n.labourCount('Mason', 1)), findsNothing);
    expect(find.text(labels.labourCleared), findsOneWidget);
    await tapAndSettle(tester, find.text(labels.undo));
    expect(find.text(app.l10n.labourCount('Mason', 1)), findsOneWidget);
    expect(find.text(app.l10n.labourCount('Helper', 8)), findsOneWidget);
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

    await tapAndSettle(tester, find.byTooltip(app.l10n.moveLabour('Steel')));
    await tapAndSettle(
      tester,
      find.descendant(of: find.byType(AlertDialog), matching: find.text('Baner')),
    );
    await tapAndSettle(tester, find.text('Kothrud').last);
    await tapAndSettle(tester, find.text(app.l10n.move));
    expect(find.text(app.l10n.labourCount('Steel', 3)), findsNothing);
    await tapAndSettle(tester, find.byKey(DayPage.siteSelectorKey));
    await tapAndSettle(tester, find.text('Kothrud'));
    expect(find.text(app.l10n.labourCount('Steel', 6)), findsOneWidget);
  });

  testWidgets('only archived trades with saved counts stay editable', (tester) async {
    final app = await pumpApp(
      tester,
      seed: (db) async {
        await insertSite(db, 'a', 'Baner');
        await insertLabour(db, 'one', siteId: 'a', tradeId: 'Steel');
        await db.update('trades', {'archived': 1});
      },
    );
    await tapAndSettle(tester, find.text(app.l10n.labourCount('Steel', 3)));
    expect(find.byType(TextField), findsOneWidget);
    await tester.enterText(find.byType(TextField), '4');
    await tapAndSettle(tester, find.text(app.l10n.save));
    expect(find.text(app.l10n.labourCount('Steel', 4)), findsOneWidget);
  });

  testWidgets('move picker accepts a source beyond the normal calendar range', (tester) async {
    final date = testToday.addDays(366);
    final app = await pumpApp(
      tester,
      seed: (db) async {
        await insertSite(db, 'a', 'Baner');
        await insertLabour(db, 'one', siteId: 'a', tradeId: 'Steel', date: '$date');
      },
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DayPage)),
      listen: false,
    );
    container.read(selectedDateProvider.notifier).select(date);
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.byTooltip(app.l10n.moveLabour('Steel')));
    await tapAndSettle(tester, find.byIcon(Icons.calendar_today));
    expect(
      tester.widget<DatePickerDialog>(find.byType(DatePickerDialog)).initialDate,
      date.toDateTime(),
    );
  });
}
