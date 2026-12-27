/// The six kinds of entry, in the day page's section order (SPEC Screens 1).
enum EntryKind {
  workDone('work_notes'),
  labour('labour_counts'),
  materials('material_logs'),
  quotations('quotations'),
  bills('contractor_bills'),
  payments('payments');

  const EntryKind(this.table);

  /// The table holding this kind's entries.
  final String table;

  /// Kinds with at most one entry set per date + site, so the add grid
  /// reads "Edit" for them once the day has one.
  bool get onePerDay => this == workDone || this == labour;

  /// The add grid's order (SPEC Screens 2).
  static const addGridOrder = [materials, labour, workDone, quotations, bills, payments];
}
