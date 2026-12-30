import 'local_date.dart';

enum PricingMethod { unit, day, lumpSum }

/// Quantity x rate in whole paise, rounded to the nearest paisa; null while
/// the rate is pending. Computed when shown, never stored.
int? quotationAmountPaise(double quantity, int? ratePaise) =>
    ratePaise == null ? null : (quantity * ratePaise).round();

/// A material or labour quotation, pending while [ratePaise] is null.
class Quotation {
  const Quotation({
    required this.id,
    required this.siteId,
    required this.date,
    this.materialId,
    this.quantity,
    this.unit,
    this.workCategoryId,
    this.contractorId,
    this.description,
    this.pricingMethod = PricingMethod.unit,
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
    materialId: row['material_id'] as String?,
    workCategoryId: row['work_category_id'] as String?,
    contractorId: row['contractor_id'] as String?,
    description: row['description'] as String?,
    pricingMethod: switch (row['pricing_method']) {
      final String name => PricingMethod.values.byName(name),
      _ => row.containsKey('pricing_method') ? null : PricingMethod.unit,
    },
    quantity: (row['quantity'] as num?)?.toDouble(),
    unit: row['unit'] as String?,
    spec: row['spec'] as String?,
    vendorId: row['vendor_id'] as String?,
    ratePaise: row['rate_paise'] as int?,
    gstIncluded: switch (row['gst_included']) {
      null => null,
      final value => value == 1,
    },
    rateFilledAt: switch (row['rate_filled_at']) {
      final int ms => DateTime.fromMillisecondsSinceEpoch(ms),
      _ => null,
    },
    remarks: row['remarks'] as String?,
  );

  final String id;
  final String siteId;
  final LocalDate date;
  final String? workCategoryId;
  final String? contractorId;
  final String? description;
  final PricingMethod? pricingMethod;
  final String? materialId;
  final double? quantity;
  final String? unit;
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

  bool get isLabour => workCategoryId != null;

  int? get amountPaise {
    if (pricingMethod == PricingMethod.lumpSum) return ratePaise;
    final count = quantity;
    if (pricingMethod == null || count == null) return null;
    return quotationAmountPaise(count, ratePaise);
  }
}

/// A [Quotation] with the names the day page and Pending tab show.
class QuotationEntry {
  const QuotationEntry({
    required this.quotation,
    required this.materialName,
    this.vendorName,
    this.workCategoryName,
    this.contractorName,
  });

  final Quotation quotation;
  final String materialName;
  final String? vendorName;
  final String? workCategoryName;
  final String? contractorName;

  String get categoryName => workCategoryName ?? materialName;
  String? get partyName => contractorName ?? vendorName;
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
