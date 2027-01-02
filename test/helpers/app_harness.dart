import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_sharing_intent/model/sharing_file.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/app.dart';
import 'package:trackit/data/database.dart';
import 'package:trackit/data/last_used.dart';
import 'package:trackit/data/providers.dart';
import 'package:trackit/l10n/generated/app_localizations.dart';
import 'package:trackit/models/entry_kind.dart';
import 'package:trackit/models/local_date.dart';
import 'package:trackit/widgets/day_section.dart';
import 'package:trackit/services/pickers.dart';
import 'package:trackit/services/export_service.dart';
import 'package:trackit/services/backup_service.dart';

import 'fake_attachments.dart';

export 'fake_attachments.dart';
export 'seed.dart';

/// The pumped app's database and preferences, for arranging and checking state.
class AppHarness {
  AppHarness(this.db, this.prefs, this.l10n, this.clock, this.attachments);

  final Database db;

  /// The app's attachments: rows only, no files.
  final FakeAttachmentRepository attachments;
  /// The app's clock. Set `clock.now` to move time, e.g. past midnight.
  final TestClock clock;
  final SharedPreferences prefs;
  final AppLocalizations l10n;

  LastUsed get lastUsed => LastUsed(prefs);
}

/// The widget tests' "today" at start: Saturday 26 Dec 2026, the same day
/// as `seedDate`.
const testToday = LocalDate(2026, 12, 26);

/// The file every fake photo picker returns.
const pickedPhoto = '/picked/challan.jpg';

/// A clock the test moves by hand.
class TestClock {
  DateTime now = DateTime(2026, 12, 26, 9);
}

/// Pumps [TrackItApp] on a fresh in-memory database, then taps open the
/// Log page's [openSections].
///
/// The no-isolate ffi factory runs SQLite on this isolate, so the app's own
/// queries finish inside the widget test's fake-async zone and
/// `pumpAndSettle` sees their results.
Future<AppHarness> pumpApp(
  WidgetTester tester, {
  ExportService? exports,
  BackupService? backups,
  Stream<List<SharedFile>> shares = const Stream.empty(),
  Map<String, Object> prefsValues = const {},
  Future<void> Function(Database db)? seed,
  List<EntryKind> openSections = const [],
}) async {
  SharedPreferences.setMockInitialValues(prefsValues);
  final prefs = await SharedPreferences.getInstance();
  final db = await openAppDatabase(databaseFactoryFfiNoIsolate, inMemoryDatabasePath);
  addTearDown(db.close);
  if (seed != null) await seed(db);
  final l10n = await AppLocalizations.delegate.load(const Locale('en'));
  final clock = TestClock();
  final attachments = FakeAttachmentRepository(db);
  Future<List<String>> pick() async => const [pickedPhoto];

  await tester.pumpWidget(ProviderScope(
    overrides: [
      if (exports != null) exportServiceProvider.overrideWithValue(exports),
      backupServiceProvider.overrideWithValue(backups ?? _EmptyBackups()),
      sharedFilesProvider.overrideWithValue(shares),
      databaseProvider.overrideWithValue(db),
      lastUsedProvider.overrideWithValue(LastUsed(prefs)),
      clockProvider.overrideWithValue(() => clock.now),
      attachmentRepositoryProvider.overrideWith((ref) async => attachments),
      photoPickersProvider.overrideWithValue(PhotoPickers(camera: pick, gallery: pick, screenshot: pick, files: pick)),
    ],
    child: const TrackItApp(),
  ));
  await tester.pumpAndSettle();
  for (final kind in openSections) {
    final header = find.byKey(DaySection.headerKey(kind));
    await tester.ensureVisible(header);
    await tester.tap(header);
    await tester.pumpAndSettle();
  }
  return AppHarness(db, prefs, l10n, clock, attachments);
}

/// The bottom-nav tab labelled [label].
Finder navTab(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

class _EmptyBackups extends Fake implements BackupService {
  @override
  Future<int> storageBytes() async => 0;
}
