import 'package:sqflite/sqflite.dart';

import 'builtins.dart';
import 'schema.dart';

/// Opens (or creates) the TrackIt database at [path] with the full schema
/// and the built-in materials and trades.
///
/// Trial era: any change of [version] in either direction drops every table
/// and recreates the schema, so old data is wiped. Replace with migrations
/// before the release APK (SPEC "Schema versions").
Future<Database> openAppDatabase(
  DatabaseFactory factory,
  String path, {
  int version = schemaVersion,
}) {
  return factory.openDatabase(
    path,
    options: OpenDatabaseOptions(
      version: version,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, _) => _createSchema(db),
      onUpgrade: (db, _, _) => _wipeAndRecreate(db),
      onDowngrade: (db, _, _) => _wipeAndRecreate(db),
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

Future<void> _wipeAndRecreate(Database db) async {
  final tables = await db.query(
    'sqlite_master',
    columns: ['name'],
    where: "type = 'table' AND name NOT LIKE 'sqlite_%' AND name != 'android_metadata'",
  );
  final batch = db.batch();
  // onUpgrade runs in a transaction, where `foreign_keys = OFF` is ignored.
  // Deferring the check to commit lets parents drop before their children.
  batch.execute('PRAGMA defer_foreign_keys = ON');
  for (final table in tables) {
    batch.execute('DROP TABLE IF EXISTS "${table['name']}"');
  }
  await batch.commit(noResult: true);
  await _createSchema(db);
}
