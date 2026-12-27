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
import 'package:trackit/models/local_date.dart';

export 'seed.dart';

/// The pumped app's database and preferences, for arranging and checking state.
class AppHarness {
  AppHarness(this.db, this.prefs, this.l10n);

  final Database db;
  final SharedPreferences prefs;
  final AppLocalizations l10n;

  LastUsed get lastUsed => LastUsed(prefs);
}

/// The widget tests' fixed "today": Saturday 26 Dec 2026, the same day as
/// `seedDate`.
const testToday = LocalDate(2026, 12, 26);

/// Pumps [TrackItApp] on a fresh in-memory database.
///
/// The no-isolate ffi factory runs SQLite on this isolate, so the app's own
/// queries finish inside the widget test's fake-async zone and
/// `pumpAndSettle` sees their results.
Future<AppHarness> pumpApp(
  WidgetTester tester, {
  Map<String, Object> prefsValues = const {},
  Future<void> Function(Database db)? seed,
}) async {
  SharedPreferences.setMockInitialValues(prefsValues);
  final prefs = await SharedPreferences.getInstance();
  final db = await openAppDatabase(databaseFactoryFfiNoIsolate, inMemoryDatabasePath);
  addTearDown(db.close);
  if (seed != null) await seed(db);
  final l10n = await AppLocalizations.delegate.load(const Locale('en'));

  await tester.pumpWidget(ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      lastUsedProvider.overrideWithValue(LastUsed(prefs)),
      todayProvider.overrideWithValue(testToday),
    ],
    child: const TrackItApp(),
  ));
  await tester.pumpAndSettle();
  return AppHarness(db, prefs, l10n);
}

/// The bottom-nav tab labelled [label].
Finder navTab(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));
