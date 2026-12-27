/// An item of a Manage pick list: site, material, trade, contractor or vendor.
abstract interface class PickListItem {
  String get id;
  String get name;

  /// Archived items leave pickers but stay valid for old entries.
  bool get archived;
}

/// The items a picker offers: active ones, plus the one with [keepId] even
/// if archived, so an existing record keeps its choice.
List<T> pickable<T extends PickListItem>(Iterable<T> items, {String? keepId}) =>
    [for (final item in items) if (!item.archived || item.id == keepId) item];
