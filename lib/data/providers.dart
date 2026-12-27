import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';

import 'last_used.dart';

/// The open database. `main` overrides this with the real one; tests
/// override it with an in-memory ffi database.
final databaseProvider = Provider<Database>(
  (ref) => throw UnimplementedError('databaseProvider must be overridden'),
);

/// Last-used site, material type and payment mode.
final lastUsedProvider = Provider<LastUsed>(
  (ref) => throw UnimplementedError('lastUsedProvider must be overridden'),
);
