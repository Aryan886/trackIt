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

Check the teal theme and yellow diary launcher icon on the device.

## What to cover

Focus on what loses or corrupts the engineer's record:

- **Money:** paise conversion, parsing typed rupees, Indian grouping (1,25,000.50). Never a double in storage.
- **Dates:** local `YYYY-MM-DD`, an entry at 11:58 pm stays on its day, string sort = date sort, range bounds inclusive.
- **Schema:** all 13 tables and the SPEC's indexes exist; `UNIQUE` rules hold; upgrades keep records and deleted seed choices, migrated backups restore on fresh installs, and downgrades preserve the newer file.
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

Pump the app with `pumpApp` from `test/helpers/app_harness.dart`. It overrides the database, preferences and clock with an in-memory database, mock preferences and a `TestClock` that starts on Sat 26 Dec 2026; set `app.clock.now` to move time (for example past midnight, then send `AppLifecycleState.resumed`). Never touch the real file system. The database uses `databaseFactoryFfiNoIsolate`, which runs SQLite on the test's own isolate, so the app's queries finish inside the widget test's fake-async zone and `pumpAndSettle` sees their results. The isolate-backed `databaseFactoryFfi` hangs there. Arrange data with the `seed` callback and the inserts in `test/helpers/seed.dart`. Find widgets by the localised string from `app.l10n` or by a widget's public `ValueKey`, not a hardcoded literal, so a copy change does not break tests. Formatted dates (`Sat, 26 Dec 2026`) are the exception: they are checked as literals.

```dart
final app = await pumpApp(tester, seed: (db) => insertSite(db, 'a', 'Kothrud'));
await tester.tap(find.byKey(DayPage.addButtonKey));
await tester.pumpAndSettle();
expect(find.text(app.l10n.addMaterial), findsOneWidget);
```

## Coverage targets

- `lib/utils/` and `lib/models/`: every public function has a test; aim for ~100% lines.
- `lib/data/`: every repository rule in SPEC "Rules the code follows" has at least one test.
- Screens: one widget test per screen for render + main action; one per milestone flow (e.g. add material, save).
- No overall percentage gate; a rule from SPEC with no test is a gap.

## Custom material units

- [ ] Create Tiles with only boxes. Add pieces while logging, save and reopen. Both choices appear and boxes stays selected by default.
- [ ] Choose pieces and enable **Make this the default unit**. Check the next log starts with pieces. Earlier entries keep their quantities and units.
- [ ] Replace a custom material’s only unit in Manage. Saving with zero units must show validation. Cancel a log after adding a new unit and check that the material is unchanged.

## GPay screenshot checks

On 1 January 2027, the signed 0.3.0+3 release passed an Android 11 emulator check in airplane mode. A synthetic English receipt shared through Android SEND on cold and warm launches produced ₹1,23,456.70, 26 Dec 2026 and the correct leading-zero UPI ID. Saving and sharing again showed the original payee, site, amount and date in the duplicate warning. The parser handles the missing ₹ symbol observed in this fixture. The checks below still need real phone and sender testing.

- [ ] Fresh install in airplane mode. Scan one English GPay image from the gallery. Check ₹1,23,456.70 before and after saving, including the site total. Check leading zeros in the UPI ID.
- [ ] Share from WhatsApp on cold and warm launches. Try a caption, two images, and a PDF. Payment accepts one image only. Try GPay Share separately and record its payload type without recording personal details. Direct GPay sharing remains unverified.
- [ ] Replace or remove the image during scanning. Confirm no stale values appear. Edit a field while scanning and check the choice between both values.
- [ ] Check incomplete, pending, failed and incoming receipts. Cancel confirmation, then explicitly override. Check duplicate warnings across sites and clearing the optional ID.
- [ ] Reopen saved proof, zoom for legibility, replace, cancel, remove, delete and undo. Check low storage and backup restore. Confirm the gallery original is unchanged.

## Device checklist (each trial APK)

Install the signed release APK on Android 9–11. Use a fresh emulator for the first-launch checks and a phone for the camera and sharing flows. Keep the paper diary during the first trial.

- [ ] Verify the APK signature with `apksigner verify --verbose`.
- [ ] Check TrackIt’s yellow diary icon and teal actions. Add a site and confirm that the site survives a force-stop and relaunch.
- [ ] Check the Pending and Overview instructions before adding entries. Check the empty Manage lists with the keyboard closed.

- [ ] App installs and opens.
- [ ] Four bottom tabs switch; back button exits from Log.
- [ ] Data survives killing the app and reopening.
- [ ] (From Milestone 5) camera, gallery, file picker and WhatsApp share-in work.
- [ ] In Manage, add a work category and verify it stays separate from labour trades. Add another during a Type A quotation. Enter per-unit, daily and lump-sum prices and compare the amounts in Overview, PDF and Excel.
- [ ] Share images and a PDF to Quotation for both types. Save pending without quantity, then reopen from Pending to add the party and price. Verify order, preview and removal. Change type, cancel once and then confirm. Verify site, date, remarks and files remain.
- [ ] Restore a v2 backup and check material quotation dates, rates and pending status. Make and restore a v3 backup containing labour quotations and attachments.
- [ ] Choose Bill after sharing multiple WhatsApp images with TrackIt closed and again with it open. Check the site, date, page order and separate bills. Delete one and check the other still opens.
- [ ] Share before creating a site. Add a site and confirm the bill still needs Save. Try a PDF and check its first-page preview.
- [ ] Export a filtered site and date range. Open both files and check totals, pending rates, ₹ grouping and excluded kinds.
- [ ] Include a multi-page bill PDF, a bill photo and work photos. Check captions, page order, each switch independently and a large export without running out of memory.
- [ ] Check the low-storage warning, cancellation, a missing attachment and the warning above 50 MB.
- [ ] Share each format to a WhatsApp or email draft without sending. Save to Downloads, reopen and check the filename and contents.

- [ ] Manage shows storage and initially says Never. Cancel a backup share and check the date stays unchanged. Share to Drive or WhatsApp, check one ZIP arrives and the date survives a restart.
- [ ] On a spare install, cancel a restore and verify existing entries remain. Confirm the same ZIP, open restored entries, photos and PDFs, and verify after a restart. Try an unrelated ZIP and check nothing changes.
- [ ] With less than twice the estimated backup size free, check the storage warning appears before sharing and Cancel stops the backup.

## Current gaps

Slice 1 covers money, dates, ids, last-used preferences, the schema and upgrades, and the four-tab shell. Slice 2 adds the sites repository (duplicates, archive, reorder, delete-or-archive), per-kind day counts, the first-launch gate, the date and site selectors, the add grid and Manage > Sites. The other repositories and totals are still to come. The calendar picker is only checked to open; choosing a day from it is not tested. Last-used site across a restart is covered in two halves (saving writes the preference; launching reads it), not by relaunching one app. Slice 5 adds material entries: quantity parsing, day totals, the material-logs repository, single-page attachment removal, and the add / edit / move / delete-with-Undo flows. Widget tests use `FakeAttachmentRepository` (rows, no files), so the real file-first delete is covered only by `attachment_repository_test.dart`. Moving an entry's date from the edit screen is checked in the repository, not through the calendar. Slice 8 adds quotations: the paise amount, the quotations repository (vendor before rate, rates above zero, `rate_filled_at` on add, edit and fill, Pending order and grouping with archived sites), the add sheet (Skip, Save + add another vendor, last-used GST), edit and delete with Undo, and the Pending tab with its badge and fill-in sheet. Moving a quotation's date from its edit screen is checked in the repository, not through the calendar. Slice 10 adds payments: the payee resolver (contractor, vendor, typed, ambiguous, blank), the payments repository (exactly one payee column per `payee_type`, also when an edit changes the payee's kind; amount above zero; earlier typed names), the add sheet (suggestions, exact-name linking, ambiguous names, last-used mode), the day total, and edit and delete with Undo. Moving a payment's date from its edit screen is checked in the repository, not through the calendar. Slice 11 adds the Overview: calendar ranges (Monday weeks, month ends, year boundaries, inclusive ends), the overview repository (date groups newest first, sites in sort order, site and kind filters combined, archived sites), the totals (like material, type and unit only, received apart from used, worker-days per trade, bill sums in paise with blank amounts counted, payees merged ignoring case and spaces, largest first), and the screen (default filters, Today and This week, totals card collapse, empty state, archived tag in the site picker, every kind opening its day-page editor, labour saved there updating the totals, delete with Undo hiding a row and its totals until the Overview has reloaded). Overview tests use a tall view, since its list builds rows lazily. The Custom range is checked in `DateRange` but not through the date-range picker. Slice 11b (Overview redesign) adds the totals summary figures (distinct materials, worker-days, billed, paid), the totals card opening collapsed on its summary line and expanding into name / figure pairs, the summary following the kind filter, and labour as one line of chips with no Move icon on Log and Overview, whose day sheet still opens Move (and now loads trades and counts itself). Day cards, kind icons, the one-line filter bar and the work note thumbnail are visual only and are checked on the phone; the thumbnail's photo count is checked through its screen-reader label.
