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

Future<void> insertPayment(Database db, String id, {required String siteId, String date = seedDate}) {
  return db.insert('payments', {
    'id': id, 'site_id': siteId, 'log_date': date, 'payee_type': 'other',
    'payee_name': 'Tea stall', 'amount_paise': 100, 'mode': 'cash',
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
