import 'package:uuid/uuid.dart';

const _uuid = Uuid();

/// A random v4 uuid for every row id, so data can sync later without clashes.
String newId() => _uuid.v4();
