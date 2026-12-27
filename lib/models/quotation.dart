import 'local_date.dart';

/// Quantity x rate in whole paise, rounded to the nearest paisa; null while
/// the rate is pending. Computed when shown, never stored.
int? quotationAmountPaise(double quantity, int? ratePaise) =>
    ratePaise == null ? null : (quantity * ratePaise).round();

/// One `quotations` row: a vendor's rate for a quantity of a material,
/// logged on a date at a site. Pending while [ratePaise] is null.
class Quotation {
  const Quotation({
    required this.id,
    required this.siteId,
    required this.date,
    required this.materialId,
    required this.quantity,
    required this.unit,
    this.spec,
    this.vendorId,
    this.ratePaise,
    this.gstIncluded,
    this.rateFilledAt,
    this.remarks,
  });

  factory Quotation.fromRow(Map<String, Object?> row) => Quotation(
    id: row['id']! as String,
    siteId: row['site_id']! as String,
    date: LocalDate.parse(row['log_date']! as String),
    materialId: row['material_id']! as String,
    quantity: (row['quantity']! as num).toDouble(),
    unit: row['unit']! as String,
    spec: row['spec'] as String?,
    vendorId: row['vendor_id'] as String?,
    ratePaise: row['rate_paise'] as int?,
    gstIncluded: switch (row['gst_included']) { null => null, final value => value == 1 },
    rateFilledAt: switch (row['rate_filled_at']) {
      final int ms => DateTime.fromMillisecondsSinceEpoch(ms),
      _ => null,
    },
    remarks: row['remarks'] as String?,
  );

  final String id;
  final String siteId;
  final LocalDate date;
  final String materialId;
  final double quantity;
  final String unit;
  final String? spec;
  final String? vendorId;

  /// Rate per [unit]; null = pending.
  final int? ratePaise;

  /// Null until the rate is filled.
  final bool? gstIncluded;

  /// When the rate was filled, which may be after [date].
  final DateTime? rateFilledAt;
  final String? remarks;

  bool get isPending => ratePaise == null;

  int? get amountPaise => quotationAmountPaise(quantity, ratePaise);
}

/// A [Quotation] with the names the day page and Pending tab show.
class QuotationEntry {
  const QuotationEntry({required this.quotation, required this.materialName, this.vendorName});

  final Quotation quotation;
  final String materialName;
  final String? vendorName;
}

/// One site's pending quotations on the Pending tab, oldest first.
class PendingSiteGroup {
  const PendingSiteGroup({
    required this.siteId,
    required this.siteName,
    required this.archived,
    required this.entries,
  });

  final String siteId;
  final String siteName;
  final bool archived;
  final List<QuotationEntry> entries;
}
