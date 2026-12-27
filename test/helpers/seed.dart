/// Rows inserted straight into the database, for arranging tests. Only the
/// NOT NULL columns are filled, so a schema change is fixed here once.
library;

import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/utils/ids.dart';

const seedDate = '2026-12-26';

Future<void> insertSite(Database db, String id, String name,
    {int sortOrder = 0, bool archived = false}) {
  return db.insert('sites', {
    'id': id, 'name': name, 'sort_order': sortOrder,
    'archived': archived ? 1 : 0, 'created_at': 0,
  });
}

/// A cash payment of [amountPaise] (Rs 1 by default) to the typed name
/// [payeeName], or to [contractorId] or [vendorId] when given.
Future<void> insertPayment(Database db, String id,
    {required String siteId, String date = seedDate, String payeeName = 'Tea stall',
    String? contractorId, String? vendorId, int amountPaise = 100}) {
  return db.insert('payments', {
    'id': id, 'site_id': siteId, 'log_date': date,
    'payee_type': contractorId != null ? 'contractor' : vendorId != null ? 'vendor' : 'other',
    'contractor_id': contractorId, 'vendor_id': vendorId,
    'payee_name': contractorId == null && vendorId == null ? payeeName : null,
    'amount_paise': amountPaise, 'mode': 'cash',
    'created_at': 0, 'updated_at': 0,
  });
}

Future<void> insertWorkNote(Database db, String id, {required String siteId, String date = seedDate}) {
  return db.insert('work_notes', {
    'id': id, 'site_id': siteId, 'log_date': date, 'body': 'Slab cast',
    'created_at': 0, 'updated_at': 0,
  });
}

/// Inserts trade [tradeId] (if missing) and a [count] (3 by default) for it.
Future<void> insertLabour(Database db, String id,
    {required String siteId, required String tradeId, String date = seedDate, int count = 3}) async {
  await db.insert('trades', {'id': tradeId, 'name': tradeId, 'is_builtin': 1, 'sort_order': 0},
      conflictAlgorithm: ConflictAlgorithm.ignore);
  await db.insert('labour_counts', {
    'id': id, 'site_id': siteId, 'log_date': date, 'trade_id': tradeId,
    'count': count, 'created_at': 0, 'updated_at': 0,
  });
}

Future<void> insertContractor(Database db, String id, String name,
    {String? tradeId, String? phone, int sortOrder = 0}) {
  return db.insert('contractors', {
    'id': id, 'name': name, 'trade_id': tradeId, 'phone': phone, 'sort_order': sortOrder,
  });
}

Future<void> insertVendor(Database db, String id, String name, {String? phone, int sortOrder = 0}) {
  return db.insert('vendors', {'id': id, 'name': name, 'phone': phone, 'sort_order': sortOrder});
}

/// A [type] entry (received by default) of [quantity] (2) [unit] of
/// [materialId], optionally from [vendorId].
Future<void> insertMaterialLog(Database db, String id,
    {required String siteId, required String materialId, String? vendorId,
    String unit = 'nos', String date = seedDate, String type = 'received', double quantity = 2,
    int createdAt = 0}) {
  return db.insert('material_logs', {
    'id': id, 'site_id': siteId, 'log_date': date, 'type': type,
    'material_id': materialId, 'quantity': quantity, 'unit': unit, 'vendor_id': vendorId,
    'created_at': createdAt, 'updated_at': createdAt,
  });
}

/// A bill with one page, for [amountPaise] (none by default).
Future<void> insertBill(Database db, String id,
    {required String siteId, String date = seedDate, int? amountPaise, String? contractorId}) async {
  await db.insert('contractor_bills', {
    'id': id, 'site_id': siteId, 'log_date': date, 'contractor_id': contractorId,
    'amount_paise': amountPaise, 'source': 'gallery', 'created_at': 0, 'updated_at': 0,
  });
  await db.insert('attachments', {
    'id': 'page-$id', 'owner_type': 'contractor_bill', 'owner_id': id, 'page_order': 0,
    'file_path': 'files/2026-12/${newId()}.jpg', 'file_type': 'image', 'size_bytes': 1, 'added_at': 0,
  });
}

/// A pending quotation for [quantity] [unit] of [materialId], optionally
/// from [vendorId].
Future<void> insertQuotation(Database db, String id,
    {required String siteId, required String materialId, String date = seedDate,
    String? vendorId, double quantity = 200, String unit = 'bags'}) {
  return db.insert('quotations', {
    'id': id, 'site_id': siteId, 'log_date': date, 'material_id': materialId,
    'quantity': quantity, 'unit': unit, 'vendor_id': vendorId,
    'created_at': 0, 'updated_at': 0,
  });
}
