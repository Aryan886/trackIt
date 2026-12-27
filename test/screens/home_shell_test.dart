import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/screens/home_shell.dart';

import '../helpers/app_harness.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  Finder navTab(String label) =>
      find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

  testWidgets('shows four tabs labelled from the ARB file', (tester) async {
    final app = await pumpApp(tester);
    final l10n = app.l10n;
    for (final label in [l10n.navLog, l10n.navOverview, l10n.navPending, l10n.navManage]) {
      expect(navTab(label), findsOneWidget);
    }
  });

  testWidgets('opens on the Log tab', (tester) async {
    await pumpApp(tester);
    expect(find.byKey(HomeTab.log.screenKey), findsOneWidget);
    expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, 0);
  });

  testWidgets('tapping a tab selects it and shows its screen', (tester) async {
    final app = await pumpApp(tester);
    for (final tab in [...HomeTab.values.skip(1), HomeTab.log]) {
      await tester.tap(navTab(tab.label(app.l10n)));
      await tester.pumpAndSettle();
      expect(find.byKey(tab.screenKey), findsOneWidget, reason: tab.name);
      expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, tab.index);
    }
  });
}
