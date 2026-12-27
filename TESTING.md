# TrackIt testing strategy

How TrackIt is tested. [SPEC.md](SPEC.md) says what the app must do; this file says how we prove it.

Run everything with `flutter test`. `flutter analyze` must be clean.

## Pyramid

| Layer | Share | Tool | Lives in |
| --- | --- | --- | --- |
| Unit: pure Dart helpers and models | Most | `flutter_test` | `test/utils/`, `test/models/` |
| Data: schema, repositories, totals | Some | `sqflite_common_ffi` in-memory DB | `test/data/` |
| Widget: screens and flows | Some | `flutter_test` + `ProviderScope` overrides | `test/screens/`, `test/widgets/` |
| Device: real phone checks | Few, manual | the developer's Android phone | checklist below |

No golden or screenshot tests in v1: the theme will change at Milestone 8.

## What to cover

Focus on what loses or corrupts the engineer's record:

- **Money:** paise conversion, parsing typed rupees, Indian grouping (1,25,000.50). Never a double in storage.
- **Dates:** local `YYYY-MM-DD`, an entry at 11:58 pm stays on its day, string sort = date sort, range bounds inclusive.
- **Schema:** all 12 tables and the SPEC's indexes exist; `UNIQUE` rules hold; a schema-version bump wipes and recreates.
- **Repository rules** (from Milestone 2): labour and work-note upserts, the payee check, quantity/count/amount > 0, duplicate names ignoring case and spaces, delete-or-archive.
- **Totals:** only like units and like types are added; received never netted against used.
- **Attachments:** file first, database second, file undone if the database fails.
- **UI:** every user-facing string comes from ARB; flows reach the right screen.

Skip: trivial getters, generated `AppLocalizations`, framework widgets, copied BillBox code that is not yet used.

## How to write each kind

### Unit

Pure functions take their inputs (a `DateTime`, a clock) as arguments, so tests need no mocks.

```dart
test('11:58 pm stays on its day', () {
  expect(LocalDate.fromDateTime(DateTime(2026, 12, 26, 23, 58)).toString(), '2026-12-26');
});
```

### Data

Open a fresh in-memory database per test through the same `openAppDatabase` the app uses, so the schema under test is the real one.

```dart
setUpAll(() => sqfliteFfiInit());
late Database db;
setUp(() async => db = await openAppDatabase(databaseFactoryFfi, inMemoryDatabasePath));
tearDown(() => db.close());
```

Check structure through `sqlite_master`; check rules by inserting rows and expecting `DatabaseException`s or upsert results.

### Widget

Pump `TrackItApp` (or a screen) inside a `ProviderScope` that overrides the database and preferences providers with an in-memory ffi database and mock preferences; never touch the real file system. Open them inside `tester.runAsync`, since real I/O does not finish in the widget test's fake-async zone. Find widgets by the localised string read from `AppLocalizations`, not a hardcoded literal, so a copy change does not break tests. See `test/screens/home_shell_test.dart`.

```dart
await tester.pumpWidget(ProviderScope(
  overrides: [
    databaseProvider.overrideWithValue(db),
    lastUsedProvider.overrideWithValue(LastUsed(prefs)),
  ],
  child: const TrackItApp(),
));
final l10n = await AppLocalizations.delegate.load(const Locale('en'));
await tester.tap(find.text(l10n.navManage));
```

## Coverage targets

- `lib/utils/` and `lib/models/`: every public function has a test; aim for ~100% lines.
- `lib/data/`: every repository rule in SPEC "Rules the code follows" has at least one test.
- Screens: one widget test per screen for render + main action; one per milestone flow (e.g. add material, save).
- No overall percentage gate; a rule from SPEC with no test is a gap.

## Device checklist (each trial APK)

Run on the developer's Android phone (no Android 9 check needed), installed with `flutter install` or the APK:

- [ ] App installs and opens.
- [ ] Four bottom tabs switch; back button exits from Log.
- [ ] Data survives killing the app and reopening.
- [ ] (From Milestone 5) camera, gallery, file picker and WhatsApp share-in work.
- [ ] (From Milestone 7) a large PDF export completes without running out of memory; low-storage warning shows.

## Current gaps

Slice 1 covers money, dates, ids, last-used preferences, the schema and wipe, and the four-tab shell. Repository rules and totals arrive with Milestone 2.
