import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/app.dart';
import 'package:trackit/data/database.dart';
import 'package:trackit/data/last_used.dart';
import 'package:trackit/data/providers.dart';
import 'package:trackit/l10n/generated/app_localizations.dart';
import 'package:trackit/screens/home_shell.dart';

void main() {
  late AppLocalizations l10n;
  setUpAll(() async {
    sqfliteFfiInit();
    l10n = await AppLocalizations.delegate.load(const Locale('en'));
  });

  Future<void> pumpApp(WidgetTester tester) async {
    // Real async I/O (ffi DB, prefs) must run outside the fake-async zone.
    final (db, prefs) = await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      return (
        await openAppDatabase(databaseFactoryFfi, inMemoryDatabasePath),
        await SharedPreferences.getInstance(),
      );
    }) as (Database, SharedPreferences);
    addTearDown(() => tester.runAsync(db.close));

    await tester.pumpWidget(ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        lastUsedProvider.overrideWithValue(LastUsed(prefs)),
      ],
      child: const TrackItApp(),
    ));
    await tester.pumpAndSettle();
  }

  Finder navTab(String label) =>
      find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

  testWidgets('shows four tabs labelled from the ARB file', (tester) async {
    await pumpApp(tester);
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
    await pumpApp(tester);
    for (final tab in [...HomeTab.values.skip(1), HomeTab.log]) {
      await tester.tap(navTab(tab.label(l10n)));
      await tester.pumpAndSettle();
      expect(find.byKey(tab.screenKey), findsOneWidget, reason: tab.name);
      expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, tab.index);
    }
  });
}
