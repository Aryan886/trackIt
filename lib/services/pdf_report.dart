import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
// The package's public save() buffers every image and the entire output.
// Keep its per-object stream API confined to this writer.
// ignore: implementation_imports
import 'package:pdf/src/pdf/format/stream.dart';
import 'package:pdf/widgets.dart' as pw;

import '../data/overview_repository.dart';
import '../models/entry_kind.dart';
import '../utils/quantity.dart';
import '../widgets/day_section.dart' show kindTitle;
import 'report.dart';

typedef ReportImage = ({String caption, Uint8List bytes});

Future<void> writePdf(Report report, File file, Stream<ReportImage> images) async {
  final font = pw.Font.ttf(await rootBundle.load('assets/fonts/CalSans.ttf'));
  final fallback = <pw.Font>[];
  if (Platform.isAndroid) {
    for (final name in ['NotoSansDevanagari-Regular.ttf', 'NotoSansDevanagari-VF.ttf']) {
      final file = File('/system/fonts/$name');
      if (await file.exists()) {
        fallback.add(pw.Font.ttf(ByteData.sublistView(await file.readAsBytes())));
        break;
      }
    }
  }
  final document = pw.Document(
    version: PdfVersion.pdf_1_4,
    theme: pw.ThemeData.withFont(base: font, bold: font, fontFallback: fallback),
  );
  final tables = pw.MultiPage(
    pageFormat: PdfPageFormat.a4.landscape,
    margin: const pw.EdgeInsets.all(28),
    maxPages: 10000,
    build: (_) => [for (final line in report.header) pw.Text(line.join('   ')), ..._sections(report)],
  );
  tables.generate(document);
  tables.postProcess(document);

  final output = await file.open(mode: FileMode.write);
  try {
    final writer = _PdfWriter(output);
    await output.writeString('%PDF-1.4\n');
    await for (final image in images) {
      final page = pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(26),
        build: (_) => pw.Column(
          children: [
            pw.Text(image.caption),
            pw.SizedBox(height: 12),
            pw.Expanded(child: pw.Image(pw.MemoryImage(image.bytes), fit: pw.BoxFit.contain)),
          ],
        ),
      );
      page.generate(document);
      page.postProcess(document);
      await writer.writeImagePage(document.document);
    }
    await writer.finish(document.document);
  } finally {
    await output.close();
  }
}

/// Write standard PDF 1.4 indirect objects, retaining only byte offsets for
/// completed pages. The page tree and subset fonts need all pages first.
class _PdfWriter {
  _PdfWriter(this.file);
  final RandomAccessFile file;
  final offsets = <int, int>{};

  Future<void> writeObject(int id, PdfStream stream) async {
    offsets[id] = await file.position();
    await file.writeFrom(stream.output());
  }

  Future<void> writeImagePage(PdfDocument document) async {
    final page = document.pdfPageList.pages.last;
    page.prepare();
    for (final image in page.xObjects.values) {
      image.prepare();
      final stream = PdfStream();
      image.output(stream);
      await writeObject(image.objser, stream);
      document.objects.remove(image);
    }
    final stream = PdfStream();
    page.output(stream);
    await writeObject(page.objser, stream);
    page.xObjects.clear();
    document.objects.remove(page);
  }

  Future<void> finish(PdfDocument document) async {
    for (final object in document.objects) {
      if (object.inUse) object.prepare();
    }
    for (final object in document.objects) {
      if (!object.inUse) continue;
      final stream = PdfStream();
      object.output(stream);
      await writeObject(object.objser, stream);
    }
    final start = await file.position();
    final size = document.objser;
    final trailer = StringBuffer('xref\n0 $size\n0000000000 65535 f \n');
    for (var id = 1; id < size; id++) {
      final offset = offsets[id];
      trailer.writeln(offset == null ? '0000000000 00000 f ' : '${offset.toString().padLeft(10, '0')} 00000 n ');
    }
    trailer.write('trailer\n<< /Size $size /Root ${document.catalog.objser} 0 R >>\nstartxref\n$start\n%%EOF\n');
    await file.writeString(trailer.toString());
  }
}

Iterable<pw.Widget> _sections(Report report) sync* {
  final groups = <String, List<OverviewSiteDay>>{};
  for (final site in report.sites) {
    groups.putIfAbsent(site.site.id, () => []).add(site);
  }
  for (final kind in report.kinds) {
    final title = kindTitle(report.labels, kind);
    if (kind == EntryKind.labour || kind == EntryKind.materials) {
      var shown = false;
      for (final group in groups.values) {
        final tables = kind == EntryKind.labour
            ? _labour(report, group)
            : [report.table(kind, pdf: true, group: group)];
        for (final table in tables) {
          if (table.rows.isEmpty) continue;
          shown = true;
          yield _heading('$title · ${group.first.site.name}');
          yield _table(table);
        }
      }
      if (!shown) yield _heading('$title —');
    } else {
      yield _heading(title);
      yield _table(report.table(kind, pdf: true));
    }
  }
}

Iterable<ReportTable> _labour(Report report, List<OverviewSiteDay> group) sync* {
  final trades = {
    for (final day in group)
      for (final line in day.labour) line.tradeId: line.tradeName,
  };
  final ids = trades.keys.toList();
  for (var start = 0; start < ids.length; start += 8) {
    final columns = ids.sublist(start, min(start + 8, ids.length));
    final table = ReportTable([report.labels.dateLabel, for (final id in columns) trades[id]!]);
    final totals = <String, int>{};
    for (final day in group) {
      if (day.labour.isEmpty) continue;
      final counts = {for (final line in day.labour) line.tradeId: line.count};
      table.rows.add(['${day.date}', for (final id in columns) counts[id]]);
      for (final id in columns) {
        totals[id] = (totals[id] ?? 0) + (counts[id] ?? 0);
      }
    }
    table.totals.add([report.labels.exportWorkers, for (final id in columns) totals[id]]);
    yield table;
  }
}

pw.Widget _heading(String title) => pw.Padding(
  padding: const pw.EdgeInsets.only(top: 14, bottom: 5),
  child: pw.Text(title, style: const pw.TextStyle(fontSize: 14)),
);

// Table rows cannot span pages. Continue long notes and remarks on new
// rows, including notes made up of many short lines.
Iterable<List<String>> _printRows(ReportRow row) sync* {
  final columns = <List<String>>[];
  var height = 1;
  for (final value in row) {
    final text = value is double ? formatQuantity(value) : value?.toString() ?? '';
    final chunks = <String>[];
    final part = StringBuffer();
    var lines = 1;
    for (final rune in text.runes) {
      if (part.length >= 180 || lines > 12) {
        chunks.add(part.toString());
        part.clear();
        lines = 1;
      }
      part.writeCharCode(rune);
      if (rune == 10) lines++;
    }
    chunks.add(part.toString());
    columns.add(chunks);
    height = max(height, chunks.length);
  }
  for (var i = 0; i < height; i++) {
    yield [for (final column in columns) i < column.length ? column[i] : ''];
  }
}

pw.Widget _table(ReportTable table) => pw.TableHelper.fromTextArray(
  headers: table.columns,
  data: [
    for (final row in [...table.rows, ...table.totals]) ..._printRows(row),
  ],
  headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey800),
  headerStyle: const pw.TextStyle(color: PdfColors.white, fontSize: 10),
  cellStyle: const pw.TextStyle(fontSize: 10),
  cellAlignment: pw.Alignment.centerLeft,
  border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
);
