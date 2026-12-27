/// Rows inserted straight into the database, for arranging tests. Only the
/// NOT NULL columns are filled, so a schema change is fixed here once.
library;

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const seedDate = '2026-12-26';

Future<void> insertSite(Database db, String id, String name,
    {int sortOrder = 0, bool archived = false}) {
  return db.insert('sites', {
    'id': id, 'name': name, 'sort_order': sortOrder,
    'archived': archived ? 1 : 0, 'created_at': 0,
  });
}

/// A cash payment of Rs 1 to the typed name [payeeName].
Future<void> insertPayment(Database db, String id,
    {required String siteId, String date = seedDate, String payeeName = 'Tea stall'}) {
  return db.insert('payments', {
    'id': id, 'site_id': siteId, 'log_date': date, 'payee_type': 'other',
    'payee_name': payeeName, 'amount_paise': 100, 'mode': 'cash',
    'created_at': 0, 'updated_at': 0,
  });
}

Future<void> insertWorkNote(Database db, String id, {required String siteId, String date = seedDate}) {
  return db.insert('work_notes', {
    'id': id, 'site_id': siteId, 'log_date': date, 'body': 'Slab cast',
    'created_at': 0, 'updated_at': 0,
  });
}

/// Inserts trade [tradeId] (if missing) and a count of 3 for it.
Future<void> insertLabour(Database db, String id,
    {required String siteId, required String tradeId, String date = seedDate}) async {
  await db.insert('trades', {'id': tradeId, 'name': tradeId, 'is_builtin': 1, 'sort_order': 0},
      conflictAlgorithm: ConflictAlgorithm.ignore);
  await db.insert('labour_counts', {
    'id': id, 'site_id': siteId, 'log_date': date, 'trade_id': tradeId,
    'count': 3, 'created_at': 0, 'updated_at': 0,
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

/// A received entry of 2 [unit] of [materialId], optionally from [vendorId].
Future<void> insertMaterialLog(Database db, String id,
    {required String siteId, required String materialId, String? vendorId,
    String unit = 'nos', String date = seedDate}) {
  return db.insert('material_logs', {
    'id': id, 'site_id': siteId, 'log_date': date, 'type': 'received',
    'material_id': materialId, 'quantity': 2.0, 'unit': unit, 'vendor_id': vendorId,
    'created_at': 0, 'updated_at': 0,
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
