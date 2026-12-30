import 'package:excel/excel.dart';

import '../data/overview_repository.dart';
import '../data/overview_totals.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/entry_kind.dart';
import '../models/local_date.dart';
import '../models/material_log.dart';
import '../utils/money.dart';
import '../widgets/day_section.dart' show kindTitle;
import '../widgets/material_type.dart';
import '../widgets/payment_labels.dart';
import '../utils/quotation_labels.dart';

typedef ReportRow = List<Object?>;

class ReportTable {
  ReportTable(this.columns);

  final List<String> columns;
  final List<ReportRow> rows = [];
  final List<ReportRow> totals = [];
}

/// A snapshot of the visible Overview, including its pending Undo exclusions.
class Report {
  Report(this.filter, this.days, this.labels, this.generated);

  final OverviewFilter filter;
  final List<OverviewDay> days;
  final AppLocalizations labels;
  final LocalDate generated;
  final billFiles = <String, List<String>>{};

  late final sites = [for (final day in days) ...day.sites];
  late final siteNames = {for (final site in sites) site.site.name}.join(', ');
  late final totals = overviewTotals(
    days,
    materialOrder: const [],
    tradeOrder: const [],
  );
  Iterable<EntryKind> get kinds => EntryKind.values.where(filter.shows);

  String fileName({required bool pdf}) {
    final range = filter.range;
    final name = filter.siteId == null ? 'All_sites' : sites.first.site.name;
    final safe = name.replaceAll(RegExp(r'[\\/:*?"<>|\s]+'), '_');
    final short = String.fromCharCodes(safe.runes.take(50));
    return 'SiteLog_${short}_${range.start}_to_${range.end}.${pdf ? 'pdf' : 'xlsx'}';
  }

  List<List<String>> get header => [
    [labels.siteLabel, siteNames],
    [labels.rangeFilterLabel, '${filter.range.start} – ${filter.range.end}'],
    [labels.exportGenerated, '$generated'],
  ];

  ReportTable table(
    EntryKind kind, {
    bool pdf = false,
    List<OverviewSiteDay>? group,
  }) => switch (kind) {
    EntryKind.workDone => _workDone(),
    EntryKind.labour => _labour(),
    EntryKind.materials => _materials(group),
    EntryKind.quotations => _quotations(pdf),
    EntryKind.bills => _bills(pdf),
    EntryKind.payments => _payments(),
  };

  ReportTable _workDone() {
    final table = ReportTable([
      labels.dateLabel,
      labels.siteLabel,
      labels.viewNotes,
    ]);
    for (final site in sites) {
      final note = site.workNote;
      if (note != null) {
        table.rows.add(['${site.date}', site.site.name, note.body]);
      }
    }
    return table;
  }

  ReportTable _labour() {
    final table = ReportTable([
      labels.dateLabel,
      labels.siteLabel,
      labels.viewTrade,
      labels.exportWorkers,
    ]);
    for (final site in sites) {
      for (final line in site.labour) {
        table.rows.add([
          '${site.date}',
          site.site.name,
          line.tradeName,
          line.count,
        ]);
      }
    }
    final total = labels.overviewTotals;
    for (final item in totals.labour) {
      table.totals.add([total, null, item.tradeName, item.workerDays]);
    }
    return table;
  }

  ReportTable _materials(List<OverviewSiteDay>? group) {
    final table = ReportTable([
      labels.dateLabel,
      if (group == null) labels.siteLabel,
      labels.viewType,
      labels.materialLabel,
      labels.viewSize,
      labels.quantityLabel,
      labels.unitLabel,
      labels.supplierLabel,
      labels.viewRemarks,
    ]);
    for (final site in group ?? sites) {
      for (final entry in site.materials) {
        final log = entry.log;
        table.rows.add([
          '${site.date}',
          if (group == null) site.site.name,
          materialTypeLabel(labels, log.type),
          entry.materialName,
          log.spec,
          log.quantity,
          log.unit,
          entry.vendorName,
          log.remarks,
        ]);
      }
    }
    final total = labels.overviewTotals;
    final materials = group == null
        ? totals.materials
        : materialTotals(group.expand((day) => day.materials));
    for (final item in materials) {
      table.totals.add([
        total,
        if (group == null) null,
        materialTypeLabel(labels, item.type),
        item.materialName,
        null,
        item.quantity,
        item.unit,
        null,
        null,
      ]);
    }
    return table;
  }

  ReportTable _quotations(bool pdf) {
    final table = ReportTable([
      labels.dateLabel,
      labels.siteLabel,
      labels.viewType,
      labels.quotationItem,
      labels.quotationParty,
      labels.pricingMethod,
      labels.quantityLabel,
      labels.unitLabel,
      labels.viewRate,
      labels.viewAmount,
      labels.exportGst,
    ]);
    for (final site in sites) {
      for (final entry in site.quotations) {
        final quote = entry.quotation;
        table.rows.add([
          '${site.date}',
          site.site.name,
          quotationType(labels, quote),
          entry.categoryName,
          entry.partyName,
          pricingLabel(labels, quote),
          quote.quantity,
          quote.unit,
          quote.isPending && pdf ? labels.ratePending : _money(quote.ratePaise),
          _money(quote.amountPaise),
          switch (quote.gstIncluded) {
            true => labels.exportIncluded,
            false => labels.exportExcluded,
            null => null,
          },
        ]);
      }
    }
    return table;
  }

  ReportTable _bills(bool pdf) {
    final table = ReportTable([
      labels.dateLabel,
      labels.siteLabel,
      labels.viewContractor,
      labels.viewTrade,
      labels.billNumber,
      labels.viewAmount,
      if (!pdf) labels.exportFiles,
    ]);
    for (final site in sites) {
      for (final bill in site.bills) {
        table.rows.add([
          '${site.date}',
          site.site.name,
          bill.contractor,
          bill.trade,
          bill.number,
          _money(bill.amountPaise),
          if (!pdf) billFiles[bill.id]?.join(', '),
        ]);
      }
    }
    final total = labels.overviewTotals;
    table.totals.add([
      total,
      null,
      null,
      null,
      null,
      formatPaise(totals.billsPaise),
      if (!pdf) null,
    ]);
    return table;
  }

  ReportTable _payments() {
    final table = ReportTable([
      labels.dateLabel,
      labels.siteLabel,
      labels.payeeLabel,
      labels.modeLabel,
      labels.viewAmount,
      labels.viewNotes,
    ]);
    for (final site in sites) {
      for (final entry in site.payments) {
        final payment = entry.payment;
        table.rows.add([
          '${site.date}',
          site.site.name,
          entry.payeeName,
          paymentModeLabel(labels, payment.mode),
          formatPaise(payment.amountPaise),
          payment.notes,
        ]);
      }
    }
    final total = labels.overviewTotals;
    for (final item in totals.payees) {
      table.totals.add([
        total,
        null,
        item.name,
        null,
        formatPaise(item.amountPaise),
        null,
      ]);
    }
    table.totals.add([
      labels.totalPaid,
      null,
      null,
      null,
      formatPaise(totals.paymentsPaise),
      null,
    ]);
    return table;
  }

  List<int> excelBytes() {
    final book = Excel.createExcel();
    book.rename('Sheet1', kindTitle(labels, kinds.first));
    for (final kind in kinds) {
      final sheet = book[kindTitle(labels, kind)];
      final section = table(kind);
      final widths = List.filled(section.columns.length, 16);
      final heading = CellStyle(bold: true);
      final wrapped = CellStyle(textWrapping: TextWrapping.WrapText);
      final metadata = header;
      for (final row in [
        ...metadata,
        section.columns,
        ...section.rows,
        ...section.totals,
      ]) {
        final rowIndex = sheet.maxRows;
        final emphasized =
            rowIndex == metadata.length ||
            rowIndex > metadata.length + section.rows.length;
        final cells = <CellValue?>[];
        for (final (index, value) in row.indexed) {
          cells.add(switch (value) {
            null => null,
            int number => IntCellValue(number),
            double number => DoubleCellValue(number),
            _ => TextCellValue('$value'),
          });
          final width = value.toString().length + 3;
          if (width > widths[index]) widths[index] = width.clamp(16, 64);
        }
        sheet.appendRow(cells);
        for (final (index, value) in row.indexed) {
          if (value == null) continue;
          final bold = emphasized || (rowIndex < metadata.length && index == 0);
          final wrap =
              value is String && (value.length > 60 || value.contains('\n'));
          if (bold || wrap) {
            final cell = sheet.cell(
              CellIndex.indexByColumnRow(
                columnIndex: index,
                rowIndex: rowIndex,
              ),
            );
            cell.cellStyle = bold ? heading : wrapped;
          }
        }
      }
      for (final (index, width) in widths.indexed) {
        sheet.setColumnWidth(index, width.toDouble());
      }
    }
    final bytes = book.encode();
    if (bytes == null) throw StateError('Excel encoding failed');
    return bytes;
  }
}

String? _money(int? paise) => paise == null ? null : formatPaise(paise);
