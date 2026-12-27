import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/data/database.dart';
import 'package:trackit/data/work_notes_repository.dart';
import 'package:trackit/models/attachment.dart';
import 'package:trackit/models/local_date.dart';

import '../helpers/fake_attachments.dart';
import '../helpers/seed.dart';

void main() {
  setUpAll(sqfliteFfiInit);
  late WorkNotesRepository notes;
  late FakeAttachmentRepository photos;
  const day = LocalDate(2026, 12, 26);

  setUp(() async {
    final db = await openAppDatabase(databaseFactoryFfi, inMemoryDatabasePath);
    addTearDown(db.close);
    await insertSite(db, 'a', 'Baner');
    await insertSite(db, 'b', 'Kothrud', sortOrder: 1);
    photos = FakeAttachmentRepository(db);
    notes = WorkNotesRepository(db);
  });

  test('saving twice updates the same note and moving to an empty day keeps its id', () async {
    final id = await notes.save('a', day, 'First');
    expect(await notes.save('a', day, 'Second'), id);
    expect((await notes.forDay('a', day))!.body, 'Second');
    final next = day.addDays(1);
    expect(await notes.save('a', next, 'Second', editingId: id), id);
    expect(await notes.forDay('a', day), isNull);
    expect((await notes.forDay('a', next))!.id, id);
  });

  test('a blank note with no photos cannot replace existing text', () async {
    final id = await notes.save('a', day, 'First');
    await expectLater(notes.save('a', day, '  ', editingId: id), throwsArgumentError);
    expect((await notes.forDay('a', day))!.body, 'First');
  });

  test('moving onto another note appends edited text and keeps both sets of photos in order', () async {
    final target = await notes.save('b', day, 'Slab cast');
    final source = await notes.save('a', day, 'Started');
    const owner = AttachmentOwner.workNote;
    await photos.add(owner, target, ['first']);
    await photos.add(owner, source, ['second', 'third']);
    final before = [...await photos.list(owner, target), ...await photos.list(owner, source)];

    expect(await notes.save('b', day, 'Curing done', editingId: source), target);
    expect(await notes.forDay('a', day), isNull);
    final merged = (await notes.forDay('b', day))!;
    expect(merged.body, 'Slab cast\nCuring done');
    expect(merged.photoCount, 3);
    final after = await photos.list(owner, target);
    expect(after.map((photo) => photo.id), before.map((photo) => photo.id));
    expect(after.map((photo) => photo.pageOrder), [0, 1, 2]);
  });
}
