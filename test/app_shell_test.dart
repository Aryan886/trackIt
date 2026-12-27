import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackit/app.dart';
import 'package:trackit/l10n/generated/app_localizations.dart';

void main() {
  late AppLocalizations l10n;
  setUpAll(() async => l10n = await AppLocalizations.delegate.load(const Locale('en')));

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: TrackItApp()));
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
    expect(find.byKey(const ValueKey('screen-log')), findsOneWidget);
  });

  testWidgets('tapping a tab shows its screen', (tester) async {
    await pumpApp(tester);
    final screens = {
      l10n.navOverview: 'screen-overview',
      l10n.navPending: 'screen-pending',
      l10n.navManage: 'screen-manage',
      l10n.navLog: 'screen-log',
    };
    for (final MapEntry(key: label, value: screenKey) in screens.entries) {
      await tester.tap(navTab(label));
      await tester.pumpAndSettle();
      expect(find.byKey(ValueKey(screenKey)), findsOneWidget, reason: label);
    }
  });
}
