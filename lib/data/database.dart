import 'package:sqflite/sqflite.dart';

import 'builtins.dart';
import 'schema.dart';

/// Opens (or creates) the TrackIt database at [path] with the full schema
/// and the built-in materials and trades.
Future<Database> openAppDatabase(DatabaseFactory factory, String path) {
  return factory.openDatabase(
    path,
    options: OpenDatabaseOptions(
      version: schemaVersion,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, _) => _createSchema(db),
      onUpgrade: _upgrade,
      onDowngrade: (_, current, target) async {
        throw StateError('Cannot downgrade TrackIt database from $current to $target.');
      },
    ),
  );
}

Future<void> _createSchema(Database db) async {
  final batch = db.batch();
  for (final statement in schemaStatements) {
    batch.execute(statement);
  }
  seedBuiltins(batch);
  await batch.commit(noResult: true);
}

// sqflite runs the whole upgrade in one transaction, including user_version.
Future<void> _upgrade(Database db, int current, int target) async {
  for (var version = current + 1; version <= target; version++) {
    switch (version) {
      case 2:
        for (final table in ['contractors', 'vendors']) {
          await db.execute('ALTER TABLE $table ADD COLUMN sort_order INTEGER NOT NULL DEFAULT 0');
          // Preserve insertion order, including gaps left by deleted rows.
          await db.execute('UPDATE $table SET sort_order = rowid - 1');
        }
      case 3:
        final batch = db.batch();
        batch.execute(createWorkCategories);
        seedWorkCategories(batch);
        batch.execute('ALTER TABLE quotations RENAME TO old_quotations');
        batch.execute(createQuotations);
        batch.execute('''
INSERT INTO quotations (
  id, site_id, log_date, material_id, quantity, unit, spec, vendor_id,
  rate_paise, gst_included, rate_filled_at, remarks, created_at, updated_at
)
SELECT id, site_id, log_date, material_id, quantity, unit, spec, vendor_id,
       rate_paise, gst_included, rate_filled_at, remarks, created_at, updated_at
FROM old_quotations ORDER BY rowid''');
        batch.execute('DROP TABLE old_quotations');
        for (final statement in quotationIndexes) {
          batch.execute(statement);
        }
        await batch.commit(noResult: true);
      case 4:
        await db.execute(addPaymentId);
        await db.execute(paymentIdIndex);
      default:
        throw StateError('Missing TrackIt migration to version $version.');
    }
  }
}
