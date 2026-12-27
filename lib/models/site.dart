/// The site the day page opens on: the last-used one if it is still active,
/// else the first active site in [sites] (already in sort order). Null when
/// no site is active, which sends the Log tab to the Add site form.
Site? pickActiveSite(List<Site> sites, {required String? lastUsedId}) {
  final active = sites.where((s) => !s.archived);
  return active.where((s) => s.id == lastUsedId).firstOrNull ?? active.firstOrNull;
}

/// A building site. Every entry hangs off one.
class Site {
  const Site({
    required this.id,
    required this.name,
    this.location,
    this.archived = false,
    required this.sortOrder,
  });

  factory Site.fromRow(Map<String, Object?> row) => Site(
        id: row['id']! as String,
        name: row['name']! as String,
        location: row['location'] as String?,
        archived: row['archived'] == 1,
        sortOrder: row['sort_order']! as int,
      );

  final String id;
  final String name;

  /// Optional address or area.
  final String? location;

  /// Archived sites leave the picker but stay valid for old entries.
  final bool archived;
  final int sortOrder;
}
