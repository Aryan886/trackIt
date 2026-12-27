import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:path/path.dart' as p;

import '../models/entry_enums.dart';
import 'image_compressor.dart';

class AttachmentStorage {
  AttachmentStorage(this.root, {this.compress = compressImageToJpeg});

  final Directory root;
  final Future<Uint8List> Function(String) compress;

  Directory get pendingDeletes => Directory(p.join(root.path, '.deleting'));

  String pathFor(String month, String id, AttachmentFileType type) {
    final extension = type == AttachmentFileType.pdf ? 'pdf' : 'jpg';
    return 'files/$month/$id.$extension';
  }

  Future<File> stageDelete(File file) async {
    await pendingDeletes.create(recursive: true);
    return file.rename(
      p.join(pendingDeletes.path, p.basenameWithoutExtension(file.path)),
    );
  }

  Future<void> removeFiles(Iterable<File> files) async {
    for (final file in files) {
      try {
        if (await file.exists()) await file.delete();
      } on FileSystemException catch (error) {
        debugPrint('Could not remove ${file.path}: $error');
      }
    }
  }

  File resolve(String path) {
    if (!RegExp(r'^files/\d{4}-\d{2}/[a-f0-9-]{36}\.(jpg|pdf)$')
        .hasMatch(path)) {
      throw FormatException('Invalid attachment path', path);
    }
    return File(p.joinAll([root.path, ...p.posix.split(path)]));
  }

  Future<void> save(
    String source,
    AttachmentFileType type,
    File destination,
  ) async {
    await destination.parent.create(recursive: true);
    if (type == AttachmentFileType.pdf) {
      await File(source).copy(destination.path);
    } else {
      await destination.writeAsBytes(await compress(source));
    }
  }
}
