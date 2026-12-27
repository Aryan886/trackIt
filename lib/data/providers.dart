import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';

import '../models/local_date.dart';
import 'day_repository.dart';
import 'last_used.dart';
import 'sites_repository.dart';

/// The open database. `main` overrides this with the real one; tests
/// override it with an in-memory ffi database.
final databaseProvider = Provider<Database>(
  (ref) => throw UnimplementedError('databaseProvider must be overridden'),
);

/// Last-used site, material type and payment mode.
final lastUsedProvider = Provider<LastUsed>(
  (ref) => throw UnimplementedError('lastUsedProvider must be overridden'),
);

/// Today's local date, read once at start. Tests override it with a fixed day.
final todayProvider = Provider<LocalDate>((ref) => LocalDate.today());

final sitesRepositoryProvider = Provider<SitesRepository>(
  (ref) => SitesRepository(ref.watch(databaseProvider)),
);

final dayRepositoryProvider = Provider<DayRepository>(
  (ref) => DayRepository(ref.watch(databaseProvider)),
);
