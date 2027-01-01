import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:archive/archive_io.dart';
import 'package:disk_space_plus/disk_space_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';

import '../data/builtins.dart';
import '../data/schema.dart';
import 'attachment_storage.dart';

Future<int> _freeBytes(String path) async {
  final space = await DiskSpacePlus().getFreeDiskSpaceForPath(path);
  if (space == null) throw StateError('Could not check storage for $path');
  return (space * 1024 * 1024).floor();
}

class BackupService {
  BackupService(this.db, this.root, this.cache, this.factory, {this.freeBytes = _freeBytes});

  final DatabaseFactory factory;

  final Database db;
  final Directory root;
  final Directory cache;
  final Future<int> Function(String) freeBytes;

  Directory get _files => Directory(p.join(root.path, 'files'));

  Future<int> storageBytes() async {
    var bytes = await File(db.path).length();
    final wal = File('${db.path}-wal');
    if (await wal.exists()) bytes += await wal.length();
    if (await _files.exists()) {
      await for (final file in _files.list(recursive: true, followLinks: false)) {
        if (file is File) bytes += await file.length();
      }
    }
    return bytes;
  }

  Future<bool> backup(Future<bool> Function(int, int) confirm) async {
    final zip = await create(confirm);
    if (zip == null) return false;
    try {
      final result = await SharePlus.instance.share(ShareParams(files: [XFile(zip.path, mimeType: 'application/zip')]));
      return result.status == ShareResultStatus.success;
    } finally {
      await removeTemporary(zip.parent);
    }
  }

  Future<File?> pickBackup() async {
    final picked = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['zip']);
    if (picked.isEmpty) return null;
    final path = picked.single.path;
    if (path == null) throw StateError('Picker returned no local ZIP');
    return File(path);
  }

  Future<void> releasePick(File zip) async {
    if (!p.isWithin(p.join(cache.path, 'file_picker'), zip.path)) return;
    try {
      if (await zip.exists()) await zip.delete();
    } on FileSystemException catch (error) {
      debugPrint('Could not remove cached backup: $error');
    }
  }

  Future<File?> create(Future<bool> Function(int, int) confirm) async {
    final needed = 2 * await storageBytes();
    final available = await freeBytes(cache.path);
    if (available < needed && !await confirm(needed, available)) return null;

    final folder = await cache.createTemp('trackit-backup-');
    final zip = File(p.join(folder.path, 'TrackIt-${DateTime.now().millisecondsSinceEpoch}.zip'));
    try {
      // Include committed WAL pages, then exclude writers while reading the snapshot.
      await db.rawQuery('PRAGMA wal_checkpoint(TRUNCATE)');
      await db.transaction((transaction) async {
        final wal = File('${db.path}-wal');
        if (await wal.exists() && await wal.length() > 0) {
          throw StateError('The database changed during backup');
        }
        await _checkAttachments(transaction, root);
        await _writeZip(zip, File(db.path), _files);
      });
      return zip;
    } catch (_) {
      await removeTemporary(folder);
      rethrow;
    }
  }

  Directory get _stage => Directory(p.join(root.path, '.restore'));
  Directory get _previous => Directory(p.join(_stage.path, 'previous'));

  // The marker commits with the rows. After a process death it tells us
  // which files belong to the database SQLite recovered.
  Future<void> recoverRestore() async {
    final committed = (await db.rawQuery("SELECT 1 FROM sqlite_master WHERE type='table' AND name='restore_complete'"))
        .isNotEmpty;
    if (!committed && await _previous.exists()) {
      if (await _files.exists()) await _files.delete(recursive: true);
      await _previous.rename(_files.path);
    }
    if (await _stage.exists()) await _stage.delete(recursive: true);
    if (committed) await db.execute('DROP TABLE restore_complete');
  }

  Future<void> restore(File zip) async {
    await recoverRestore();
    await _stage.create();
    try {
      final staged = await _extractZip(zip, _stage);
      final source = await factory.openDatabase(
        p.join(_stage.path, 'trackit.db'),
        options: OpenDatabaseOptions(readOnly: true, singleInstance: false),
      );
      try {
        final version = await source.getVersion();
        final tables = await _validate(source, version);
        await db.transaction((transaction) async {
          await transaction.execute('PRAGMA defer_foreign_keys = ON');
          for (final table in tables.reversed) {
            await transaction.delete(table);
          }
          for (final table in tables) {
            if (version == 2 && table == 'work_categories') {
              final batch = transaction.batch();
              seedWorkCategories(batch);
              await batch.commit(noResult: true);
            } else {
              await _copyRows(source, transaction, table);
            }
          }
          await transaction.execute('CREATE TABLE restore_complete (id INTEGER)');
          await _files.create();
          await _files.rename(_previous.path);
          await staged.rename(_files.path);
        });
      } finally {
        await source.close();
      }
    } finally {
      await recoverRestore();
    }
  }

  Future<List<String>> _validate(Database source, int version) async {
    if ((version != 2 && version != 3 && version != schemaVersion) ||
        (await source.rawQuery('PRAGMA integrity_check(1)')).single.values.first != 'ok' ||
        (await source.rawQuery('PRAGMA foreign_key_check')).isNotEmpty) {
      throw const FormatException('Damaged or incompatible database');
    }
    const schema =
        "SELECT name, sql FROM sqlite_master WHERE type='table' "
        "AND name NOT LIKE 'sqlite_%' AND name != 'android_metadata' ORDER BY rowid";
    final expected = await db.rawQuery(schema);
    final actual = await source.rawQuery(schema);
    final definitions = {for (final row in actual) row['name']: _tableDefinition(row)};
    final required = {
      for (final row in expected) row['name']: _tableDefinition(row),
    };
    if (version < 4) required['payments'] = legacyPayments;
    if (version == 2) {
      required.remove('work_categories');
      required['quotations'] = legacyQuotations;
    }
    if (required.length != actual.length ||
        required.keys.any((name) => definitions[name] != required[name])) {
      throw const FormatException('Unexpected backup tables');
    }
    await _checkAttachments(source, _stage);
    return [for (final row in expected) row['name'] as String];
  }

  // SQLite appends the v1 migration column with a default for existing rows.
  // Compare only that suffix equivalently on upgraded and fresh v2 phones.
  String _tableDefinition(Map<String, Object?> row) {
    final sql = row['sql'] as String;
    if (row['name'] != 'contractors' && row['name'] != 'vendors') return sql;
    return sql.replaceFirst(
      RegExp(r'\s*,\s*sort_order INTEGER NOT NULL(?: DEFAULT 0)?\s*\)$'),
      ', sort_order INTEGER NOT NULL)',
    );
  }

  Future<void> _checkAttachments(DatabaseExecutor source, Directory directory) async {
    final storage = AttachmentStorage(directory);
    final cursor = await source.queryCursor('attachments', columns: ['file_path', 'size_bytes'], bufferSize: 200);
    try {
      while (await cursor.moveNext()) {
        final row = cursor.current;
        final file = storage.resolve(row['file_path'] as String);
        if (!await file.exists() || await file.length() != row['size_bytes']) {
          throw FormatException('Missing or incomplete attachment', file.path);
        }
      }
    } finally {
      await cursor.close();
    }
  }

  Future<void> _copyRows(Database source, Transaction transaction, String table) async {
    final cursor = await source.queryCursor(table, bufferSize: 200);
    try {
      var batch = transaction.batch();
      while (await cursor.moveNext()) {
        batch.insert(table, cursor.current);
        if (batch.length == 200) {
          await batch.commit(noResult: true);
          batch = transaction.batch();
        }
      }
      if (batch.length > 0) await batch.commit(noResult: true);
    } finally {
      await cursor.close();
    }
  }

  Future<void> removeTemporary(Directory folder) async {
    try {
      await folder.delete(recursive: true);
    } on FileSystemException catch (error) {
      debugPrint('Could not remove backup staging folder: $error');
    }
  }
}

// Photos and PDFs are already compressed. STORE keeps memory bounded on older phones.
Future<void> _writeZip(File zip, File database, Directory files) => Isolate.run(() async {
  final encoder = ZipFileEncoder()..create(zip.path);
  try {
    await encoder.addFile(database, 'trackit.db', ZipFileEncoder.STORE);
    if (files.existsSync()) {
      for (final file in files.listSync(recursive: true, followLinks: false)) {
        if (file is! File) continue;
        final name = p.split(p.relative(file.path, from: files.parent.path)).join('/');
        AttachmentStorage(files.parent).resolve(name);
        await encoder.addFile(file, name, ZipFileEncoder.STORE);
      }
    }
  } finally {
    encoder.closeSync();
  }
});

Future<Directory> _extractZip(File zip, Directory stage) => Isolate.run(() {
  final input = InputFileStream(zip.path);
  try {
    final directory = ZipDirectory.read(input);
    final files = Directory(p.join(stage.path, 'files'))..createSync();
    final storage = AttachmentStorage(stage);
    final names = <String>{};
    var remaining = zip.lengthSync();
    for (final header in directory.fileHeaders) {
      final entry = header.file!;
      final name = entry.filename;
      final bytes = entry.rawContent!;
      remaining -= bytes.length;
      if (entry.compressionMethod != ZipFile.zipCompressionStore ||
          entry.flags.isOdd ||
          !names.add(name) ||
          remaining < 0 ||
          bytes.length != entry.uncompressedSize) {
        throw const FormatException('Unexpected ZIP entry');
      }
      final file = name == 'trackit.db' ? File(p.join(stage.path, name)) : storage.resolve(name);
      file.parent.createSync(recursive: true);
      final output = file.openSync(mode: FileMode.write);
      try {
        var crc = 0;
        while (!bytes.isEOS) {
          final chunk = bytes.readBytes(min(bytes.length, 65536)).toUint8List();
          if (chunk.isEmpty) throw const FormatException('Truncated ZIP');
          crc = getCrc32(chunk, crc);
          output.writeFromSync(chunk);
        }
        if (crc != header.crc32 || crc != entry.crc32) {
          throw const FormatException('Damaged ZIP entry');
        }
      } finally {
        output.closeSync();
      }
    }
    if (!names.contains('trackit.db')) throw const FormatException('Missing database');
    return files;
  } finally {
    input.closeSync();
  }
});
