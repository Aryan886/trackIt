import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/data/attachment_repository.dart';
import 'package:trackit/data/database.dart';
import 'package:trackit/data/payments_repository.dart';
import 'package:trackit/models/payee.dart';
import 'package:trackit/data/bills_repository.dart';
import 'package:trackit/data/work_notes_repository.dart';
import 'package:trackit/models/local_date.dart';
import 'package:trackit/models/attachment.dart';
import 'package:trackit/models/entry_enums.dart';
import 'package:trackit/services/attachment_storage.dart';

void main() {
  late Database db;
  late Directory root;
  late AttachmentRepository repository;
  late File pdf;
  const note = AttachmentOwner.workNote;

  setUpAll(sqfliteFfiInit);
  setUp(() async {
    db = await openAppDatabase(databaseFactoryFfi, inMemoryDatabasePath);
    await db.execute("INSERT INTO sites VALUES ('s','Site',NULL,0,0,0)");
    await db.execute(
      "INSERT INTO work_notes VALUES ('n','s','2026-02-15','Work',0,0)",
    );
    root = await Directory.systemTemp.createTemp('trackit');
    pdf = await File('${root.path}/source.PDF').writeAsString('%PDF-1.4');
    repository = AttachmentRepository(
      db,
      AttachmentStorage(
        root,
        compress: (path) async => Uint8List.fromList([1, 2, 3]),
      ),
    );
  });
  tearDown(() async {
    await db.close();
    await root.delete(recursive: true);
  });

  test('payment proof replacement rolls back with a failed insert and deletion clears proof', () async {
    final payments = PaymentsRepository(db);
    const day = LocalDate(2026, 2, 15);
    PaymentDraft draft(int amount) => PaymentDraft(siteId: 's', date: day, payee: const NamedPayee('Tea'),
        amountPaise: amount, mode: PaymentMode.upi);
    final id = await payments.save(draft(100), attachments: repository, proof: 'first.jpg');
    final original = (await repository.list(AttachmentOwner.payment, id)).single;
    await db.execute("CREATE TRIGGER reject_proof BEFORE INSERT ON attachments BEGIN SELECT RAISE(ABORT, 'full'); END");
    await expectLater(payments.save(draft(200), paymentId: id, attachments: repository,
        proof: 'second.jpg', removed: {original.id}), throwsA(isA<DatabaseException>()));
    expect((await payments.forDay('s', day)).single.payment.amountPaise, 100);
    expect(await original.file.exists(), isTrue);
    await db.execute('DROP TRIGGER reject_proof');
    await payments.save(draft(200), paymentId: id, attachments: repository, removed: {original.id});
    expect(await original.file.exists(), isFalse);
    expect((await payments.forDay('s', day)).single.payment.amountPaise, 200);
    await payments.save(draft(200), paymentId: id, attachments: repository, proof: 'third.jpg');
    final replacement = (await repository.list(AttachmentOwner.payment, id)).single;
    await payments.delete(id, repository);
    expect(await replacement.file.exists(), isFalse);
    expect(await db.query('attachments'), isEmpty);
  });

  test('bill keeps pages in order and separates printed and log dates', () async {
    final bills = BillsRepository(db);
    const day = LocalDate(2026, 2, 15);
    final id = await bills.save(repository, siteId: 's', logDate: day,
        source: BillSource.file, pages: [pdf.path, 'photo.jpg'],
        billDate: day.addDays(-5), amountPaise: 12345);
    final bill = (await bills.forDay('s', day)).single;
    expect(bill.billDate, day.addDays(-5));
    expect(bill.amountPaise, 12345);
    expect(bill.source, BillSource.file);
    expect(bill.pageCount, 2);
    final pages = await repository.list(AttachmentOwner.contractorBill, id);
    expect(pages.map((page) => page.fileType), [AttachmentFileType.pdf, AttachmentFileType.image]);
    expect(bill.firstPath, pages.first.filePath);
  });

  test('entered bill amounts must be positive', () async {
    final bills = BillsRepository(db);
    const day = LocalDate(2026, 2, 15);
    for (final amount in [0, -1]) {
      await expectLater(
        bills.save(repository, siteId: 's', logDate: day, source: BillSource.gallery,
            pages: ['bill.jpg'], amountPaise: amount),
        throwsArgumentError,
      );
    }
    expect(await bills.forDay('s', day), isEmpty);
  });

  test('cannot create an empty bill or remove its last page', () async {
    final bills = BillsRepository(db);
    const day = LocalDate(2026, 2, 15);
    Future<String> save(List<String> pages, {String? id, Set<String> removed = const {}}) =>
        bills.save(repository, siteId: 's', logDate: day, source: BillSource.camera,
            pages: pages, editingId: id, removed: removed);

    await expectLater(save([]), throwsArgumentError);
    final id = await save(['photo.jpg']);
    final page = (await repository.list(AttachmentOwner.contractorBill, id)).single;
    await expectLater(save([], id: id, removed: {page.id}), throwsArgumentError);
    expect((await bills.forDay('s', day)).single.firstPath, page.filePath);
    expect(await page.file.exists(), isTrue);
  });

  test('a failed import leaves no empty photo-only note', () async {
    final notes = WorkNotesRepository(db);
    const date = LocalDate(2026, 2, 16);
    await expectLater(
      notes.save('s', date, '', attachments: repository, photos: ['missing.pdf']),
      throwsA(isA<FileSystemException>()),
    );
    expect(await notes.forDay('s', date), isNull);
  });

  test('failed photo replacement leaves the original work note and photo intact', () async {
    final notes = WorkNotesRepository(db);
    const date = LocalDate(2026, 2, 15);
    await repository.add(note, 'n', ['first.jpg']);
    final original = (await repository.list(note, 'n')).single;
    await db.execute("CREATE TRIGGER fail BEFORE DELETE ON attachments BEGIN SELECT RAISE(ABORT,'failed'); END");
    await expectLater(
      notes.save('s', date, 'Changed', editingId: 'n', attachments: repository,
          photos: ['new.jpg'], removed: {original.id}),
      throwsA(isA<DatabaseException>()),
    );
    expect((await notes.forDay('s', date))!.body, 'Work');
    expect((await repository.list(note, 'n')).single.id, original.id);
    expect(await original.file.exists(), isTrue);
  });

  test('appends compressed photos and unchanged PDFs in pick order', () async {
    await repository.add(note, 'n', ['photo.png', pdf.path]);
    await repository.add(note, 'n', ['photo.jpg']);
    final pages = await repository.list(note, 'n');
    expect(pages.map((page) => page.pageOrder), [0, 1, 2]);
    expect(pages.map((page) => page.sizeBytes), [3, 8, 3]);
    expect(pages[1].fileType, AttachmentFileType.pdf);
    expect(
      pages.first.filePath,
      matches(r'^files/2026-02/[a-f0-9-]{36}\.jpg$'),
    );
    expect(pages[1].filePath, endsWith('.pdf'));
    expect(await pages.first.file.readAsBytes(), [1, 2, 3]);
    expect(await pages[1].file.readAsString(), '%PDF-1.4');
  });

  test(
    'failed second insert rolls back the batch and removes both files',
    () async {
      await db.execute(
        "CREATE TRIGGER fail BEFORE INSERT ON attachments WHEN NEW.page_order=1 BEGIN SELECT RAISE(ABORT,'failed'); END",
      );
      await expectLater(
        repository.add(note, 'n', [pdf.path, pdf.path]),
        throwsA(isA<DatabaseException>()),
      );
      expect(await db.query('attachments'), isEmpty);
      expect(
        await root.list(recursive: true).where((entry) => entry is File).length,
        1,
      );
    },
  );

  test(
    'owner delete removes surviving files and rows even with a missing page',
    () async {
      await repository.add(note, 'n', [pdf.path, pdf.path]);
      final pages = await repository.list(note, 'n');
      await pages.first.file.delete();
      expect((await repository.list(note, 'n')).single.pageOrder, 1);
      await repository.deleteOwner(note, 'n');
      expect(await db.query('work_notes'), isEmpty);
      expect(await db.query('attachments'), isEmpty);
      expect(await pages.last.file.parent.list().toList(), isEmpty);
      expect(await pdf.exists(), isTrue);
    },
  );

  test(
    'a rejected owner delete restores both files and attachment rows',
    () async {
      await repository.add(note, 'n', [pdf.path, pdf.path]);
      final original = await repository.list(note, 'n');
      await db.execute(
        "CREATE TRIGGER fail BEFORE DELETE ON work_notes BEGIN SELECT RAISE(ABORT,'failed'); END",
      );
      await expectLater(
        repository.deleteOwner(note, 'n'),
        throwsA(isA<DatabaseException>()),
      );
      final restored = await repository.list(note, 'n');
      expect(restored.map((page) => page.id), original.map((page) => page.id));
      for (final page in original) {
        expect(await page.file.readAsString(), '%PDF-1.4');
      }
      expect(await db.query('work_notes'), hasLength(1));
    },
  );

  test('removing one page deletes its file and row and keeps the others', () async {
    await repository.add(note, 'n', [pdf.path, pdf.path]);
    final pages = await repository.list(note, 'n');
    await repository.remove(pages.first.id);
    expect((await repository.list(note, 'n')).map((page) => page.id), [pages.last.id]);
    expect(await pages.first.file.exists(), isFalse);
    expect(await pages.last.file.exists(), isTrue);
    expect(await db.query('work_notes'), hasLength(1));
  });

  test('a rejected page removal restores its file and row', () async {
    await repository.add(note, 'n', [pdf.path]);
    final page = (await repository.list(note, 'n')).single;
    await db.execute(
      "CREATE TRIGGER fail BEFORE DELETE ON attachments BEGIN SELECT RAISE(ABORT,'failed'); END",
    );
    await expectLater(repository.remove(page.id), throwsA(isA<DatabaseException>()));
    expect((await repository.list(note, 'n')).single.id, page.id);
    expect(await page.file.readAsString(), '%PDF-1.4');
  });

  test('concurrent imports isolate owners with the same id', () async {
    await db.execute(
      "INSERT INTO contractor_bills (id, site_id, log_date, source, created_at, updated_at) VALUES ('n','s','2026-01-10','file',0,0)",
    );
    const bill = AttachmentOwner.contractorBill;
    await Future.wait([
      repository.add(bill, 'n', [pdf.path]),
      repository.add(bill, 'n', [pdf.path]),
      repository.add(note, 'n', [pdf.path]),
    ]);
    await repository.deleteOwner(note, 'n');
    final pages = await repository.list(bill, 'n');
    expect(pages.map((page) => page.pageOrder), [0, 1]);
    expect(pages.first.filePath, startsWith('files/2026-01/'));
  });

  test(
    'recovery restores interrupted deletes and retries leftover cleanup',
    () async {
      await repository.add(note, 'n', [pdf.path, pdf.path]);
      final pages = await repository.list(note, 'n');
      final pending = await Directory('${root.path}/.deleting').create();
      for (final page in pages) {
        await page.file.rename('${pending.path}/${page.id}');
      }
      // Only the first page still has a committed row after restart.
      await db.delete(
        'attachments',
        where: 'id = ?',
        whereArgs: [pages.last.id],
      );
      await repository.recoverDeletes();
      expect(await pages.first.file.readAsString(), '%PDF-1.4');
      expect(await pages.last.file.exists(), isFalse);
      expect(await pending.list().toList(), isEmpty);
    },
  );
}
