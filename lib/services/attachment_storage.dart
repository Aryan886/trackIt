import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import '../models/entry_enums.dart';
import 'image_compressor.dart';

class AttachmentStorage {
  AttachmentStorage(this.root, {this.compress = compressImageToJpeg});

  final Directory root;
  final Future<Uint8List> Function(String) compress;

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
