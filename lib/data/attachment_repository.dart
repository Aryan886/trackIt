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
    await saveWithPhotos(owner, month, sources, (transaction) async {
      if (await _month(transaction, owner, id) != month) {
        throw StateError('Entry month changed during import');
      }
      return id;
    });
  }

  /// Import files before locking SQLite, then commit their owner and rows together.
  Future<String> saveWithPhotos(
    AttachmentOwner owner,
    String month,
    List<String> sources,
    Future<String> Function(Transaction transaction) saveOwner, {
    Set<String> removed = const {},
  }) async {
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
          'file_path': path,
          'file_type': type.name,
          'size_bytes': await file.length(),
          'added_at': DateTime.now().millisecondsSinceEpoch,
        });
      }
      return await _withStagedDeletes((transaction, staged) async {
        final id = await saveOwner(transaction);
        for (final photoId in removed) {
          await _removePage(
            transaction,
            staged,
            photoId,
            owner: owner,
            ownerId: id,
          );
        }
        if (rows.isEmpty) return id;
        final result = await transaction.rawQuery(
          'SELECT MAX(page_order) FROM attachments WHERE $_filter',
          [owner.type, id],
        );
        var next = (Sqflite.firstIntValue(result) ?? -1) + 1;
        for (final row in rows) {
          await transaction.insert('attachments', {
            ...row,
            'owner_id': id,
            'page_order': next++,
          });
        }
        return id;
      });
    } catch (_) {
      await storage.removeFiles(files);
      rethrow;
    }
  }

  Future<List<Attachment>> list(AttachmentOwner owner, String id) async {
    final groups = await listMany(owner, [id]);
    return groups[id] ?? [];
  }

  Future<Map<String, List<Attachment>>> listMany(AttachmentOwner owner, List<String> ids) async {
    final groups = <String, List<Attachment>>{};
    // Stay below older Android SQLite bind limits. Release the read
    // transaction before checking files on disk.
    if (ids.isEmpty) return groups;
    final rows = await db.transaction((transaction) async {
      final results = <Map<String, Object?>>[];
      for (var start = 0; start < ids.length; start += 500) {
        final batch = ids.skip(start).take(500).toList();
        final placeholders = List.filled(batch.length, '?').join(',');
        results.addAll(await transaction.query(
          'attachments',
          where: 'owner_type = ? AND owner_id IN ($placeholders)',
          whereArgs: [owner.type, ...batch],
          orderBy: 'owner_id, page_order',
        ));
      }
      return results;
    }, exclusive: false);
    for (final row in rows) {
      final path = row['file_path'] as String;
      final file = storage.resolve(path);
      if (!await file.exists()) continue;
      final id = row['owner_id'] as String;
      groups.putIfAbsent(id, () => []).add(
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
    return groups;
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

  Future<void> remove(String attachmentId) {
    return _withStagedDeletes(
      (transaction, staged) => _removePage(transaction, staged, attachmentId),
    );
  }

  Future<void> _removePage(
    Transaction transaction,
    Map<File, File> staged,
    String attachmentId, {
    AttachmentOwner? owner,
    String? ownerId,
  }) async {
    final rows = await transaction.query(
      'attachments',
      where: owner == null ? 'id = ?' : 'id = ? AND $_filter',
      whereArgs: [
        attachmentId,
        if (owner != null) ...[owner.type, ownerId],
      ],
    );
    if (rows.isEmpty) return;
    final file = storage.resolve(rows.single['file_path'] as String);
    if (await file.exists()) staged[file] = await storage.stageDelete(file);
    await transaction.delete(
      'attachments',
      where: 'id = ?',
      whereArgs: [attachmentId],
    );
  }

  Future<void> deleteOwner(AttachmentOwner owner, String id) {
    return _withStagedDeletes((transaction, staged) async {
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
      await transaction.delete('attachments', where: _filter, whereArgs: args);
      await transaction.delete(owner.table, where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<T> _withStagedDeletes<T>(
    Future<T> Function(Transaction transaction, Map<File, File> staged) change,
  ) async {
    // Stage by rename so rollback doesn't need a second copy of a large PDF.
    final staged = <File, File>{};
    final T result;
    try {
      result = await db.transaction(
        (transaction) => change(transaction, staged),
      );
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
    return result;
  }
}
