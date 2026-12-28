import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import 'app.dart';
import 'data/database.dart';
import 'data/last_used.dart';
import 'data/providers.dart';
import 'services/backup_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  // Needed before using plugins (sqflite, shared_preferences) ahead of runApp.
  WidgetsFlutterBinding.ensureInitialized();

  registerFontLicences();

  // Independent disk reads: run them side by side.
  final (db, prefs, cache, documents) = await (
    getDatabasesPath().then((dir) => openAppDatabase(databaseFactory, p.join(dir, 'trackit.db'))),
    SharedPreferences.getInstance(),
    getTemporaryDirectory(),
    getApplicationDocumentsDirectory(),
  ).wait;

  final backups = BackupService(db, documents, cache, databaseFactory);
  await backups.recoverRestore();

  runApp(
    ProviderScope(
      overrides: [
        backupServiceProvider.overrideWithValue(backups),
        shareCacheProvider.overrideWithValue(p.join(cache.path, 'fsi')),
        databaseProvider.overrideWithValue(db),
        lastUsedProvider.overrideWithValue(LastUsed(prefs)),
      ],
      child: const TrackItApp(),
    ),
  );
}
