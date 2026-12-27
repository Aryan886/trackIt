import 'entry_enums.dart';
import 'local_date.dart';

/// One `material_logs` row: material received, used or returned on a date
/// at a site. The unit is the one it was saved with.
class MaterialLog {
  const MaterialLog({
    required this.id,
    required this.siteId,
    required this.date,
    required this.type,
    required this.materialId,
    required this.quantity,
    required this.unit,
    this.spec,
    this.vendorId,
    this.remarks,
  });

  factory MaterialLog.fromRow(Map<String, Object?> row) => MaterialLog(
    id: row['id']! as String,
    siteId: row['site_id']! as String,
    date: LocalDate.parse(row['log_date']! as String),
    type: MaterialLogType.values.byName(row['type']! as String),
    materialId: row['material_id']! as String,
    quantity: (row['quantity']! as num).toDouble(),
    unit: row['unit']! as String,
    spec: row['spec'] as String?,
    vendorId: row['vendor_id'] as String?,
    remarks: row['remarks'] as String?,
  );

  final String id;
  final String siteId;
  final LocalDate date;
  final MaterialLogType type;
  final String materialId;
  final double quantity;
  final String unit;

  /// Size, grade or item name.
  final String? spec;

  /// The supplier; always null for [MaterialLogType.used].
  final String? vendorId;
  final String? remarks;
}

/// A [MaterialLog] with the names the day page shows.
class MaterialLogEntry {
  const MaterialLogEntry({required this.log, required this.materialName, this.vendorName, this.photoCount = 0});

  final MaterialLog log;
  final String materialName;
  final String? vendorName;
  final int photoCount;
}

/// The sum of one material, type and unit.
class MaterialTotal {
  const MaterialTotal(this.materialId, this.materialName, this.type, this.unit, this.quantity, this.entryCount);

  final String materialId;
  final String materialName;
  final MaterialLogType type;
  final String unit;
  final double quantity;

  /// How many entries were added up.
  final int entryCount;
}

/// [entries] added up per material, type and unit, in order of each
/// group's first entry. Received is never netted against used, and unlike
/// units stay apart.
List<MaterialTotal> materialTotals(Iterable<MaterialLogEntry> entries) {
  final groups = <(String, MaterialLogType, String), List<MaterialLogEntry>>{};
  for (final entry in entries) {
    final log = entry.log;
    groups.putIfAbsent((log.materialId, log.type, log.unit), () => []).add(entry);
  }
  return [
    for (final group in groups.values)
      MaterialTotal(
        group.first.log.materialId,
        group.first.materialName,
        group.first.log.type,
        group.first.log.unit,
        group.fold(0, (sum, entry) => sum + entry.log.quantity),
        group.length,
      ),
  ];
}

/// The day's [materialTotals]. Empty when no group has two or more
/// entries, since the totals would only repeat the rows.
List<MaterialTotal> dayMaterialTotals(List<MaterialLogEntry> entries) {
  final totals = materialTotals(entries);
  return totals.every((total) => total.entryCount < 2) ? const [] : totals;
}
