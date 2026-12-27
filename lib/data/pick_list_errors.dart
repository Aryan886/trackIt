/// Rules every pick list (sites, materials, trades, contractors, vendors) enforces.
library;

/// Another item already has this name, ignoring case and spaces.
class DuplicateNameException implements Exception {
  const DuplicateNameException(this.name);
  final String name;

  @override
  String toString() => 'DuplicateNameException: $name';
}

/// The name is empty once trimmed.
class BlankNameException implements Exception {
  const BlankNameException();
}

/// The item is used by an entry, so it can only be archived.
class ItemInUseException implements Exception {
  const ItemInUseException(this.id);
  final String id;

  @override
  String toString() => 'ItemInUseException: $id';
}
