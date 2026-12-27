import 'dart:io';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/attachment.dart';
import '../models/entry_enums.dart';
import '../services/attachment_storage.dart';
import '../utils/file_types.dart';
import '../utils/ids.dart';

class AttachmentRepository {
  AttachmentRepository(this.db, this.storage);

  final Database db;
  final AttachmentStorage storage;

  static const _filter = 'owner_type = ? AND owner_id = ?';

  Future<String> _month(
    DatabaseExecutor connection,
    AttachmentOwner owner,
    String id,
  ) async {
    final rows = await connection.query(
      owner.table,
      columns: ['log_date'],
      where: 'id = ?',
      whereArgs: [id],
    );
    if (rows.isEmpty) throw StateError('Missing ${owner.type} $id');
    return (rows.single['log_date'] as String).substring(0, 7);
  }

  Future<void> add(
    AttachmentOwner owner,
    String id,
    List<String> sources,
  ) async {
    if (sources.isEmpty) return;
    final month = await _month(db, owner, id);
    final files = <File>[];
    final rows = <Map<String, Object>>[];
    try {
      // Keep compression outside the write lock on older phones.
      for (final source in sources) {
        final type = attachmentFileTypeFor(source);
        if (type == null) {
          throw ArgumentError.value(source, 'source', 'Unsupported attachment');
        }
        final attachmentId = newId();
        final path = storage.pathFor(month, attachmentId, type);
        final file = storage.resolve(path);
        files.add(file);
        await storage.save(source, type, file);
        rows.add({
          'id': attachmentId,
          'owner_type': owner.type,
          'owner_id': id,
          'file_path': path,
          'file_type': type.name,
          'size_bytes': await file.length(),
          'added_at': DateTime.now().millisecondsSinceEpoch,
        });
      }
      await db.transaction((transaction) async {
        if (await _month(transaction, owner, id) != month) {
          throw StateError('Entry month changed during import');
        }
        final result = await transaction.rawQuery(
          'SELECT MAX(page_order) FROM attachments WHERE $_filter',
          [owner.type, id],
        );
        var next = (Sqflite.firstIntValue(result) ?? -1) + 1;
        for (final row in rows) {
          await transaction.insert('attachments', {
            ...row,
            'page_order': next++,
          });
        }
      });
    } catch (_) {
      await storage.removeFiles(files);
      rethrow;
    }
  }

  Future<List<Attachment>> list(AttachmentOwner owner, String id) async {
    final rows = await db.query(
      'attachments',
      where: _filter,
      whereArgs: [owner.type, id],
      orderBy: 'page_order',
    );
    final pages = <Attachment>[];
    for (final row in rows) {
      final path = row['file_path'] as String;
      final file = storage.resolve(path);
      if (!await file.exists()) continue;
      pages.add(
        Attachment(
          id: row['id'] as String,
          filePath: path,
          file: file,
          fileType: AttachmentFileType.values.byName(
            row['file_type'] as String,
          ),
          sizeBytes: row['size_bytes'] as int,
          pageOrder: row['page_order'] as int,
        ),
      );
    }
    return pages;
  }

  // Only scan staged files on startup. The primary key lookup tells us
  // whether the transaction committed before the app stopped.
  Future<void> recoverDeletes() async {
    final directory = storage.pendingDeletes;
    if (!await directory.exists()) return;
    await for (final file in directory.list(followLinks: false)) {
      if (file is! File) continue;
      final rows = await db.query(
        'attachments',
        columns: ['file_path'],
        where: 'id = ?',
        whereArgs: [p.basename(file.path)],
      );
      if (rows.isEmpty) {
        await storage.removeFiles([file]);
      } else {
        final original = storage.resolve(rows.single['file_path'] as String);
        await original.parent.create(recursive: true);
        await file.rename(original.path);
      }
    }
  }

  /// Removes one page: its file is staged first, its row deleted second,
  /// and the file put back if the database refuses.
  Future<void> remove(String attachmentId) async {
    File? original;
    File? staged;
    try {
      await db.transaction((transaction) async {
        final rows = await transaction.query(
          'attachments',
          columns: ['file_path'],
          where: 'id = ?',
          whereArgs: [attachmentId],
        );
        if (rows.isEmpty) return;
        final file = storage.resolve(rows.single['file_path'] as String);
        if (await file.exists()) {
          original = file;
          staged = await storage.stageDelete(file);
        }
        await transaction.delete(
          'attachments',
          where: 'id = ?',
          whereArgs: [attachmentId],
        );
      });
    } catch (_) {
      if (staged case final staged?) await staged.rename(original!.path);
      rethrow;
    }
    if (staged case final staged?) await storage.removeFiles([staged]);
  }

  Future<void> deleteOwner(AttachmentOwner owner, String id) async {
    // Rename on the same volume so rollback never needs another copy of a large PDF.
    final staged = <File, File>{};
    try {
      await db.transaction((transaction) async {
        final args = [owner.type, id];
        final rows = await transaction.query(
          'attachments',
          columns: ['file_path'],
          where: _filter,
          whereArgs: args,
        );
        for (final row in rows) {
          final file = storage.resolve(row['file_path'] as String);
          if (await file.exists()) {
            staged[file] = await storage.stageDelete(file);
          }
        }
        await transaction.delete(
          'attachments',
          where: _filter,
          whereArgs: args,
        );
        await transaction.delete(owner.table, where: 'id = ?', whereArgs: [id]);
      });
    } catch (_) {
      for (final entry in staged.entries) {
        try {
          await entry.value.rename(entry.key.path);
        } on FileSystemException catch (error) {
          debugPrint('Could not restore ${entry.key.path}: $error');
        }
      }
      rethrow;
    }
    await storage.removeFiles(staged.values);
  }
}
