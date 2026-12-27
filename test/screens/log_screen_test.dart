import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/models/entry_kind.dart';
import 'package:trackit/screens/add_grid.dart';
import 'package:trackit/screens/day_page.dart';
import 'package:trackit/widgets/day_section.dart';
import 'package:trackit/screens/site_form.dart';
import 'package:trackit/widgets/pick_list_form.dart';

import '../helpers/app_harness.dart';
import '../helpers/manage_helpers.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  group('first launch', () {
    testWidgets('with no sites the Log tab shows the Add site form', (tester) async {
      final app = await pumpApp(tester);
      expect(find.text(app.l10n.firstSiteTitle), findsOneWidget);
      expect(find.byType(SiteForm), findsOneWidget);
    });

    testWidgets('saving the first site opens its day page and remembers it', (tester) async {
      final app = await pumpApp(tester);
      await tester.enterText(find.byKey(PickListForm.nameFieldKey), 'Shivaji Nagar');
      await tester.tap(find.text(app.l10n.save));
      await tester.pumpAndSettle();

      expect(find.byType(SiteForm), findsNothing);
      expect(find.text('Shivaji Nagar'), findsOneWidget);
      expect(app.lastUsed.siteId, isNotNull);
    });

    testWidgets('a blank name is not saved', (tester) async {
      final app = await pumpApp(tester);
      await tester.tap(find.text(app.l10n.save));
      await tester.pumpAndSettle();
      expect(find.text(app.l10n.nameRequired), findsOneWidget);
      expect(find.byType(SiteForm), findsOneWidget);
    });

    testWidgets('when every site is archived the form shows again', (tester) async {
      final app = await pumpApp(tester,
          seed: (db) => insertSite(db, 'x', 'Old site', archived: true));
      expect(find.text(app.l10n.firstSiteTitle), findsOneWidget);
    });
  });

  group('site selector', () {
    Future<void> twoSites(Database db) async {
      await insertSite(db, 'a', 'Kothrud', sortOrder: 0);
      await insertSite(db, 'b', 'Baner', sortOrder: 1);
    }

    Finder siteSelector() => find.byKey(DayPage.siteSelectorKey);

    testWidgets('opens on the last-used site', (tester) async {
      await pumpApp(tester, seed: twoSites, prefsValues: {'last_site_id': 'b'});
      expect(find.descendant(of: siteSelector(), matching: find.text('Baner')), findsOneWidget);
    });

    testWidgets('falls back to the first active site when last-used is archived', (tester) async {
      await pumpApp(tester, prefsValues: {'last_site_id': 'x'}, seed: (db) async {
        await twoSites(db);
        await insertSite(db, 'x', 'Old', sortOrder: 2, archived: true);
      });
      expect(find.descendant(of: siteSelector(), matching: find.text('Kothrud')), findsOneWidget);
    });

    testWidgets('picking a site switches to it and remembers it', (tester) async {
      final app = await pumpApp(tester, seed: twoSites);
      await tester.tap(siteSelector());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Baner').last);
      await tester.pumpAndSettle();

      expect(find.descendant(of: siteSelector(), matching: find.text('Baner')), findsOneWidget);
      expect(app.lastUsed.siteId, 'b');
    });

    testWidgets('archived sites are not offered in the picker', (tester) async {
      await pumpApp(tester, seed: (db) async {
        await twoSites(db);
        await insertSite(db, 'x', 'Old', sortOrder: 2, archived: true);
      });
      await tester.tap(siteSelector());
      await tester.pumpAndSettle();
      expect(find.text('Old'), findsNothing);
    });
  });

  group('date selector', () {
    Future<void> oneSite(Database db) => insertSite(db, 'a', 'Kothrud');
    Finder dateText(String text) =>
        find.descendant(of: find.byKey(DayPage.dateSelectorKey), matching: find.text(text));

    testWidgets('defaults to today', (tester) async {
      await pumpApp(tester, seed: oneSite);
      expect(dateText('Sat, 26 Dec 2026'), findsOneWidget);
    });

    testWidgets('the back arrow steps to yesterday without asking', (tester) async {
      await pumpApp(tester, seed: oneSite);
      await tester.tap(find.byKey(DayPage.previousDayKey));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(dateText('Fri, 25 Dec 2026'), findsOneWidget);
    });

    testWidgets('stepping into the future asks first; cancel keeps the date', (tester) async {
      final app = await pumpApp(tester, seed: oneSite);
      await tester.tap(find.byKey(DayPage.nextDayKey));
      await tester.pumpAndSettle();
      expect(find.text(app.l10n.futureDateTitle), findsOneWidget);

      await tester.tap(find.text(app.l10n.cancel));
      await tester.pumpAndSettle();
      expect(dateText('Sat, 26 Dec 2026'), findsOneWidget);
    });

    testWidgets('confirming a future date moves to it', (tester) async {
      final app = await pumpApp(tester, seed: oneSite);
      await tester.tap(find.byKey(DayPage.nextDayKey));
      await tester.pumpAndSettle();
      await tester.tap(find.text(app.l10n.futureDateConfirm));
      await tester.pumpAndSettle();
      expect(dateText('Sun, 27 Dec 2026'), findsOneWidget);
    });

    testWidgets('moving back to today from the future does not ask', (tester) async {
      final app = await pumpApp(tester, seed: oneSite);
      await tester.tap(find.byKey(DayPage.nextDayKey));
      await tester.pumpAndSettle();
      await tester.tap(find.text(app.l10n.futureDateConfirm));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(DayPage.previousDayKey));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(dateText('Sat, 26 Dec 2026'), findsOneWidget);
    });

    testWidgets('coming back after midnight moves to the new today without asking', (tester) async {
      final app = await pumpApp(tester, seed: oneSite);
      app.clock.now = DateTime(2026, 12, 27, 0, 5);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(dateText('Sun, 27 Dec 2026'), findsOneWidget);

      // The new today is not a future date.
      await tester.tap(find.byKey(DayPage.previousDayKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(DayPage.nextDayKey));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(dateText('Sun, 27 Dec 2026'), findsOneWidget);
    });

    testWidgets('tapping the date opens a calendar', (tester) async {
      await pumpApp(tester, seed: oneSite);
      await tester.tap(find.byKey(DayPage.dateSelectorKey));
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);
    });
  });

  group('sections', () {
    Future<void> siteWithEntries(Database db) async {
      await insertSite(db, 'a', 'Kothrud');
      await insertPayment(db, 'p1', siteId: 'a');
      await insertPayment(db, 'p2', siteId: 'a');
    }

    Finder header(EntryKind kind) => find.byKey(DaySection.headerKey(kind));
    Finder body(EntryKind kind) => find.byKey(DaySection.bodyKey(kind));
    Finder countIn(EntryKind kind, int n) =>
        find.descendant(of: header(kind), matching: find.text('$n'));

    testWidgets('one section per kind in the day-page order', (tester) async {
      final app = await pumpApp(tester, seed: siteWithEntries);
      final l10n = app.l10n;
      final titles = [l10n.kindWorkDone, l10n.kindLabour, l10n.kindMaterials,
          l10n.kindQuotations, l10n.kindBills, l10n.kindPayments];
      final tops = [for (final t in titles) tester.getTopLeft(find.text(t)).dy];
      expect(tops, [...tops]..sort());
    });

    testWidgets('headers show the day\'s counts; empty sections are one line', (tester) async {
      await pumpApp(tester, seed: siteWithEntries);
      expect(countIn(EntryKind.payments, 2), findsOneWidget);
      expect(body(EntryKind.payments), findsOneWidget);
      for (final kind in EntryKind.values.where((k) => k != EntryKind.payments)) {
        expect(countIn(kind, 0), findsOneWidget, reason: kind.name);
        expect(body(kind), findsNothing, reason: kind.name);
      }
    });

    testWidgets('counts follow the selected date', (tester) async {
      await pumpApp(tester, seed: siteWithEntries);
      await tester.tap(find.byKey(DayPage.previousDayKey));
      await tester.pumpAndSettle();
      expect(countIn(EntryKind.payments, 0), findsOneWidget);
      expect(body(EntryKind.payments), findsNothing);
    });
  });

  group('add grid', () {
    Future<void> oneSite(Database db) => insertSite(db, 'a', 'Kothrud');

    testWidgets('+ opens six buttons', (tester) async {
      final app = await pumpApp(tester, seed: oneSite);
      final l10n = app.l10n;
      await tester.tap(find.byKey(DayPage.addButtonKey));
      await tester.pumpAndSettle();
      for (final label in [l10n.addMaterial, l10n.addLabour, l10n.addWorkDone,
          l10n.addQuotation, l10n.addBill, l10n.addPayment]) {
        expect(find.descendant(of: find.byType(AddGrid), matching: find.text(label)),
            findsOneWidget, reason: label);
      }
    });

    testWidgets('Labour and Work done read Edit when the day has them', (tester) async {
      final app = await pumpApp(tester, seed: (db) async {
        await oneSite(db);
        await insertLabour(db, 'l1', siteId: 'a', tradeId: 't1');
      });
      await tester.tap(find.byKey(DayPage.addButtonKey));
      await tester.pumpAndSettle();
      Finder inGrid(String text) =>
          find.descendant(of: find.byType(AddGrid), matching: find.text(text));
      expect(inGrid(app.l10n.editLabour), findsOneWidget);
      expect(inGrid(app.l10n.addLabour), findsNothing);
      expect(inGrid(app.l10n.addWorkDone), findsOneWidget);
    });

    testWidgets('Bill opens the source picker before the form', (tester) async {
      final app = await pumpApp(tester, seed: oneSite);
      await tester.tap(find.byKey(DayPage.addButtonKey));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.descendant(of: find.byType(AddGrid), matching: find.text(app.l10n.addBill)));
      expect(find.byType(AddGrid), findsNothing);
      expect(find.text(app.l10n.photoCamera), findsOneWidget);
      expect(find.text(app.l10n.photoGallery), findsOneWidget);
      expect(find.text(app.l10n.photoFiles), findsOneWidget);
    });
  });
}
