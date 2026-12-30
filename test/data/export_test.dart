import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/data/attachment_repository.dart';
import 'package:trackit/data/database.dart';
import 'package:trackit/data/overview_repository.dart';
import 'package:trackit/l10n/generated/app_localizations_en.dart';
import 'package:trackit/models/date_range.dart';
import 'package:trackit/models/entry_kind.dart';
import 'package:trackit/models/local_date.dart';
import 'package:trackit/services/attachment_storage.dart';
import 'package:trackit/services/export_service.dart';
import 'package:trackit/services/pdf_report.dart';
import 'package:trackit/services/report.dart';

import '../helpers/manage_helpers.dart';
import '../helpers/seed.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(sqfliteFfiInit);
  late Database db;
  final labels = AppLocalizationsEn();
  const date = LocalDate(2026, 12, 26);
  final range = DateRange(date, date);

  setUp(() async {
    db = await openAppDatabase(databaseFactoryFfi, inMemoryDatabasePath);
    await insertSite(db, 'k', 'Kothrud');
  });
  tearDown(() => db.close());

  test('Only selected attachments count, and storage warnings use strict boundaries', () async {
    await insertBill(db, 'bill', siteId: 'k');
    await db.insert('attachments', {
      'id': 'missing',
      'owner_type': 'contractor_bill',
      'owner_id': 'bill',
      'page_order': 0,
      'file_path': 'files/2026-12/00000000-0000-0000-0000-000000000000.pdf',
      'file_type': 'pdf',
      'size_bytes': 50000,
      'added_at': 1,
    });
    final filter = OverviewFilter(range: range);
    final days = await OverviewRepository(db).load(filter);
    final report = Report(filter, days, labels, date);
    final repository = AttachmentRepository(db, AttachmentStorage(Directory('build')));
    final plain = await ExportPlan.prepare(report, repository, pdf: true);
    expect(plain.missing, 0);
    final plan = await ExportPlan.prepare(report, repository, pdf: true, bills: true);
    expect(plan.missing, 2); // insertBill seeds one photo in addition to the PDF.
    expect(plan.lowSpace(plan.estimate * 2 - 1), isTrue);
    expect(plan.lowSpace(plan.estimate * 2), isFalse);
    expect(ExportResult(File('x'), 50000000, 0).large, isFalse);
    expect(ExportResult(File('x'), 50000001, 0).large, isTrue);
  });

  test('PDF groups labour by site, separates material types and marks pending rates', () async {
    await insertSite(db, 'b', 'Baner');
    await insertLabour(db, 'b1', siteId: 'b', tradeId: 'Mason', count: 9);
    await insertWorkNote(db, 'long', siteId: 'k');
    await db.update('work_notes', {'body': 'Floor complete\n' * 100 + 'Last line'});
    final cement = await idByName(db, 'materials', 'Cement');
    await insertLabour(db, 'a', siteId: 'k', tradeId: 'Mason', count: 3);
    await insertMaterialLog(db, 'got', siteId: 'k', materialId: cement, quantity: 12, unit: 'bags');
    await insertMaterialLog(db, 'used', siteId: 'k', materialId: cement, quantity: 8, unit: 'bags', type: 'used');
    await insertQuotation(db, 'q', siteId: 'k', materialId: cement);
    await insertBill(db, 'bill', siteId: 'k', amountPaise: 12345678);
    final filter = OverviewFilter(range: range);
    final days = await OverviewRepository(db).load(filter);
    final report = Report(filter, days, labels, date);
    expect(report.table(EntryKind.materials).totals.map((row) => row[5]), [12, 8]);
    expect(report.table(EntryKind.quotations, pdf: true).rows.single, contains('Rate pending'));
    final book = Excel.decodeBytes(await Isolate.run(report.excelBytes));
    expect(book.tables.length, 6);
    expect(book['Labour'].rows.last[3]?.value.toString(), '12');
    final quote = book['Quotations'].rows.last;
    expect(quote[2]?.value.toString(), labels.materialQuotationType);
    expect(quote[3]?.value.toString(), 'Cement');
    expect(quote[8]?.value, isNull);
    final file = File('build/export-test.pdf');
    final bytes = await File('android/app/src/main/res/mipmap-mdpi/ic_launcher.png').readAsBytes();
    await writePdf(
      report,
      file,
      Stream.fromIterable([(caption: 'First photo', bytes: bytes), (caption: 'Second photo', bytes: bytes)]),
    );
    final pdf = latin1.decode(await file.readAsBytes());
    expect(pdf, startsWith('%PDF-'));
    expect(RegExp(r'/Subtype\s*/Image').allMatches(pdf).length, greaterThanOrEqualTo(2));
    expect(pdf, endsWith('%%EOF\n'));
    final offset = int.parse(RegExp(r'startxref\s+(\d+)').firstMatch(pdf)![1]!);
    expect(pdf.substring(offset), startsWith('xref'));
  });

  test('lump sum labour exports the agreed amount without a quantity', () async {
    await insertContractor(db, 'crew', 'Patil');
    final category = (await db.query('work_categories', limit: 1)).first;
    await db.insert('quotations', {
      'id': 'work',
      'site_id': 'k',
      'log_date': date.toString(),
      'contractor_id': 'crew',
      'work_category_id': category['id'],
      'pricing_method': 'lumpSum',
      'rate_paise': 12345,
      'gst_included': 0,
      'created_at': 1,
      'updated_at': 1,
    });
    final filter = OverviewFilter(range: range);
    final report = Report(filter, await OverviewRepository(db).load(filter), labels, date);
    for (final pdf in [true, false]) {
      final row = report.table(EntryKind.quotations, pdf: pdf).rows.single;
      expect(row.sublist(2, 8), [labels.labourQuotationType, category['name'], 'Patil', labels.lumpSum, null, null]);
      expect(row[8], isNotNull);
      expect(row[9], row[8]);
      expect(row[10], labels.exportExcluded);
    }
  });

  test('Payments workbook preserves the filter, paise, payee total and filename', () async {
    await insertPayment(db, 'a', siteId: 'k', amountPaise: 12500050);
    await insertPayment(db, 'b', siteId: 'k', amountPaise: 100);
    await insertBill(db, 'excluded', siteId: 'k');
    final filter = OverviewFilter(range: range, siteId: 'k', kind: EntryKind.payments);
    final days = await OverviewRepository(db).load(filter);
    final report = Report(filter, days, labels, date);
    expect(report.fileName(pdf: false), 'SiteLog_Kothrud_2026-12-26_to_2026-12-26.xlsx');
    final book = Excel.decodeBytes(report.excelBytes());
    expect(book.tables.keys, ['Payments']);
    final rows = book['Payments'].rows.map((row) => row.map((cell) => cell?.value.toString()).toList()).toList();
    expect(rows.first, contains('Kothrud'));
    expect(rows.expand((row) => row), contains('₹1,25,000.50'));
    expect(rows[rows.length - 2], contains('₹1,25,001.50'));
    expect(rows.last, contains('₹1,25,001.50'));
  });
}
