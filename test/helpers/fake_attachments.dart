import 'dart:io';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/data/attachment_repository.dart';
import 'package:trackit/models/attachment.dart';
import 'package:trackit/models/entry_enums.dart';
import 'package:trackit/services/attachment_storage.dart';
import 'package:trackit/utils/ids.dart';

/// Attachment rows without files, so widget tests do no real file I/O
/// (which never completes inside the fake-async zone).
class FakeAttachmentRepository extends AttachmentRepository {
  FakeAttachmentRepository(Database db) : super(db, AttachmentStorage(Directory('unused')));

  /// Every source path added, in order.
  final added = <String>[];
  bool failImport = false;

  @override
  Future<String> saveWithPhotos(
    AttachmentOwner owner,
    String month,
    List<String> sources,
    Future<String> Function(Transaction transaction) saveOwner, {
    Set<String> removed = const {},
  }) async {
    if (failImport) throw StateError('Photo import failed');
    final id = await db.transaction(saveOwner);
    for (final photo in removed) {
      await remove(photo);
    }
    await add(owner, id, sources);
    return id;
  }

  @override
  Future<void> add(AttachmentOwner owner, String id, List<String> sources) async {
    final result = await db.rawQuery('SELECT MAX(page_order) FROM attachments WHERE owner_type = ? AND owner_id = ?', [
      owner.type,
      id,
    ]);
    var next = ((result.single.values.first as int?) ?? -1) + 1;
    for (final source in sources) {
      added.add(source);
      await db.insert('attachments', {
        'id': newId(),
        'owner_type': owner.type,
        'owner_id': id,
        'page_order': next++,
        'file_path': 'files/2026-12/${newId()}.jpg',
        'file_type': 'image',
        'size_bytes': 1,
        'added_at': 0,
      });
    }
  }

  @override
  Future<List<Attachment>> list(AttachmentOwner owner, String id) async {
    final rows = await db.query(
      'attachments',
      where: 'owner_type = ? AND owner_id = ?',
      whereArgs: [owner.type, id],
      orderBy: 'page_order',
    );
    return [
      for (final row in rows)
        Attachment(
          id: row['id']! as String,
          filePath: row['file_path']! as String,
          file: File(row['file_path']! as String),
          fileType: AttachmentFileType.image,
          sizeBytes: 1,
          pageOrder: row['page_order']! as int,
        ),
    ];
  }

  @override
  Future<void> remove(String attachmentId) => db.delete('attachments', where: 'id = ?', whereArgs: [attachmentId]);

  @override
  Future<void> deleteOwner(AttachmentOwner owner, String id) {
    return db.transaction((txn) async {
      await txn.delete('attachments', where: 'owner_type = ? AND owner_id = ?', whereArgs: [owner.type, id]);
      await txn.delete(owner.table, where: 'id = ?', whereArgs: [id]);
    });
  }
}
