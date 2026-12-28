import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:disk_space_plus/disk_space_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdfx/pdfx.dart';
import 'package:share_plus/share_plus.dart';

import '../data/attachment_repository.dart';
import '../models/attachment.dart';
import '../models/entry_enums.dart';
import '../models/entry_kind.dart';
import 'image_compressor.dart';
import 'pdf_report.dart';
import 'report.dart';

const _longEdge = 1200;

class ExportService {
  Future<ExportResult?> generate(ExportPlan plan, Future<bool> Function(int, int) confirm) => plan._generate(confirm);

  Future<bool> save(ExportResult result) async {
    final uri = await FilePicker.saveFileFromStream(
      fileName: p.basename(result.file.path),
      data: result.file.openRead().map(Uint8List.fromList),
      mimeType: result.mimeType,
    );
    return uri != null;
  }

  Future<void> share(ExportResult result) async {
    await SharePlus.instance.share(ShareParams(files: [XFile(result.file.path, mimeType: result.mimeType)]));
  }
}

class ExportResult {
  const ExportResult(this.file, this.size, this.missing, {this.temporaryDirectory});
  final File file;
  final Directory? temporaryDirectory;
  final int size;
  final int missing;

  bool get large => size > 50000000;

  Future<void> dispose() async {
    if (temporaryDirectory == null) return;
    try {
      if (await file.exists()) await file.delete();
      await temporaryDirectory!.delete();
    } on FileSystemException catch (error) {
      debugPrint('Could not remove temporary report: $error');
    }
  }

  String get mimeType => file.path.endsWith('.pdf')
      ? 'application/pdf'
      : 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
}

class ExportPlan {
  ExportPlan._(this.report, this.pdf);

  final Report report;
  final bool pdf;
  final _files = <({Attachment attachment, String caption})>[];
  int missing = 0;
  int estimate = 0;

  bool lowSpace(int available) => available < estimate * 2;

  static Future<ExportPlan> prepare(
    Report report,
    AttachmentRepository repository, {
    required bool pdf,
    bool bills = false,
    bool work = false,
  }) async {
    final plan = ExportPlan._(report, pdf);
    // Font/workbook overhead plus roughly 1 KB per table row.
    plan.estimate = pdf ? 250000 : 20000;
    for (final site in report.sites) {
      plan.estimate +=
          1024 *
          (1 +
              site.bills.length +
              site.labour.length +
              site.materials.length +
              site.payments.length +
              site.quotations.length);
    }
    if ((!pdf || bills) && report.filter.shows(EntryKind.bills)) {
      final entries = [
        for (final site in report.sites)
          for (final bill in site.bills)
            if (bill.pageCount > 0)
              (
                id: bill.id,
                count: bill.pageCount,
                caption: '${site.date} · ${site.site.name} · ${bill.contractor ?? report.labels.kindBills}',
              ),
      ];
      await plan._collect(repository, AttachmentOwner.contractorBill, entries);
    }
    if (pdf && work && report.filter.shows(EntryKind.workDone)) {
      final entries = [
        for (final site in report.sites)
          if (site.workNote case final note? when note.photoCount > 0)
            (
              id: note.id,
              count: note.photoCount,
              caption: '${site.date} · ${site.site.name} · ${report.labels.kindWorkDone}',
            ),
      ];
      await plan._collect(repository, AttachmentOwner.workNote, entries);
    }
    return plan;
  }

  Future<void> _collect(
    AttachmentRepository repository,
    AttachmentOwner owner,
    List<({String id, int count, String caption})> entries,
  ) async {
    final groups = await repository.listMany(owner, [for (final entry in entries) entry.id]);
    for (final entry in entries) {
      final files = groups[entry.id] ?? const <Attachment>[];
      missing += max(0, entry.count - files.length);
      if (!pdf) {
        report.billFiles[entry.id] = [for (final file in files) p.basename(file.filePath)];
        continue;
      }
      for (final attachment in files) {
        _files.add((attachment: attachment, caption: entry.caption));
        if (attachment.fileType == AttachmentFileType.pdf) {
          // A small vector PDF can expand to many JPEGs in the report.
          final document = await PdfDocument.openFile(attachment.file.path);
          try {
            estimate += max(attachment.sizeBytes, document.pagesCount * 500000);
          } finally {
            await document.close();
          }
        } else {
          estimate += attachment.sizeBytes;
        }
      }
    }
  }

  Future<ExportResult?> _generate(Future<bool> Function(int needed, int free) confirm) async {
    final cache = await getTemporaryDirectory();
    final space = await DiskSpacePlus().getFreeDiskSpaceForPath(cache.path);
    if (space == null) throw StateError('Could not check storage for ${cache.path}');
    final free = (space * 1024 * 1024).floor();
    if (lowSpace(free) && !await confirm(estimate * 2, free)) return null;

    final folder = await cache.createTemp('trackit-report-');
    final file = File(p.join(folder.path, report.fileName(pdf: pdf)));
    try {
      if (pdf) {
        await writePdf(report, file, _images());
      } else {
        final bytes = await Isolate.run(report.excelBytes);
        await file.writeAsBytes(bytes);
      }
      return ExportResult(file, await file.length(), missing, temporaryDirectory: folder);
    } catch (error) {
      try {
        await folder.delete(recursive: true);
      } on FileSystemException catch (cleanupError) {
        debugPrint('Could not remove incomplete export: $cleanupError');
      }
      rethrow;
    }
  }

  Stream<ReportImage> _images() async* {
    for (final item in _files) {
      final file = item.attachment.file;
      try {
        if (item.attachment.fileType == AttachmentFileType.image) {
          final bytes = await compressImageToJpeg(file.path, limit: _longEdge);
          yield (caption: item.caption, bytes: bytes);
        } else {
          yield* _billPages(file, item.caption);
        }
      } catch (error) {
        if (await file.exists()) rethrow;
        debugPrint('Attachment disappeared during export: $error');
        missing++;
      }
    }
  }
}

Stream<ReportImage> _billPages(File file, String caption) async* {
  final document = await PdfDocument.openFile(file.path);
  try {
    for (var index = 1; index <= document.pagesCount; index++) {
      final page = await document.getPage(index);
      try {
        final scale = _longEdge / max(page.width, page.height);
        final image = await page.render(
          width: page.width * scale,
          height: page.height * scale,
          format: PdfPageImageFormat.jpeg,
          quality: 75,
          backgroundColor: '#FFFFFF',
        );
        if (image == null) throw StateError('Cannot render page $index of ${file.path}');
        yield (caption: '$caption · $index/${document.pagesCount}', bytes: image.bytes);
      } finally {
        await page.close();
      }
    }
  } finally {
    await document.close();
  }
}
