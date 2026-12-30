import 'package:sqflite/sqflite.dart';

import '../models/attachment.dart';
import 'attachment_repository.dart';
import '../models/date_range.dart';
import '../models/local_date.dart';
import '../models/quotation.dart';
import '../utils/ids.dart';
import '../utils/names.dart';
import 'material_logs_repository.dart' show InvalidQuantityException;
import 'range_query.dart';

/// A rate was given without a vendor.
class VendorRequiredException implements Exception {
  const VendorRequiredException();
}

/// The rate is not above zero.
class InvalidRateException implements Exception {
  const InvalidRateException(this.ratePaise);
  final int ratePaise;
}

/// The fields of a quotation being saved. A null [ratePaise] saves it
/// pending, and [gstIncluded] is then dropped.
class QuotationDraft {
  const QuotationDraft({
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
    this.gstIncluded = false,
    this.remarks,
  });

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
  final int? ratePaise;
  final bool gstIncluded;
  final String? remarks;
}

/// Reads and writes `quotations`. Status is never stored: a null rate is
/// pending.
class QuotationsRepository {
  QuotationsRepository(this._db, {this.clock = DateTime.now});

  final Database _db;

  /// Stamps created, updated and rate-filled times.
  final DateTime Function() clock;

  static const _select = '''
    SELECT q.*, w.name AS work_category_name, c.name AS contractor_name, m.name AS material_name, v.name AS vendor_name,
      s.name AS site_name, s.archived AS site_archived
    FROM quotations q
    LEFT JOIN work_categories w ON w.id = q.work_category_id
    LEFT JOIN contractors c ON c.id = q.contractor_id
    LEFT JOIN materials m ON m.id = q.material_id
    JOIN sites s ON s.id = q.site_id
    LEFT JOIN vendors v ON v.id = q.vendor_id
  ''';

  /// Saves a new quotation and returns its id. Throws
  /// [InvalidQuantityException], [InvalidRateException] or
  /// [VendorRequiredException].
  Future<String> add(
    QuotationDraft draft, {
    AttachmentRepository? attachments,
    List<String> pages = const [],
  }) async {
    final id = newId();
    final now = clock().millisecondsSinceEpoch;
    final columns = _columns(draft);
    return _save(draft.date, attachments, pages, const {}, (txn) async {
      await txn.insert('quotations', {
        'id': id,
        ...columns,
        'rate_filled_at': draft.ratePaise == null ? null : now,
        'created_at': now,
        'updated_at': now,
      });
      return id;
    });
  }

  Future<String> _save(
    LocalDate date,
    AttachmentRepository? attachments,
    List<String> pages,
    Set<String> removed,
    Future<String> Function(Transaction) save,
  ) {
    if (attachments != null) {
      return attachments.saveWithPhotos(
        AttachmentOwner.quotation,
        '$date'.substring(0, 7),
        pages,
        save,
        removed: removed,
      );
    }
    if (pages.isNotEmpty || removed.isNotEmpty) {
      throw ArgumentError('Photo changes require attachment storage');
    }
    return _db.transaction(save);
  }

  /// Replaces every field of quotation [id], date and site included. The
  /// filled time is set when the rate goes from empty to filled, kept when
  /// a filled rate changes, and cleared with the rate.
  Future<void> update(
    String id,
    QuotationDraft draft, {
    AttachmentRepository? attachments,
    List<String> pages = const [],
    Set<String> removed = const {},
  }) async {
    final columns = _columns(draft);
    final now = clock().millisecondsSinceEpoch;
    await _save(draft.date, attachments, pages, removed, (txn) async {
      final rows = await txn.query(
        'quotations',
        columns: ['rate_paise', 'rate_filled_at'],
        where: 'id = ?',
        whereArgs: [id],
      );
      if (rows.isEmpty) {
        throw StateError('Missing quotation $id');
      }
      final old = rows.single;
      final filledAt = switch ((old['rate_paise'], draft.ratePaise)) {
        (_, null) => null,
        (null, _) => now,
        _ => old['rate_filled_at'] ?? now,
      };
      await txn.update(
        'quotations',
        {...columns, 'rate_filled_at': filledAt, 'updated_at': now},
        where: 'id = ?',
        whereArgs: [id],
      );
      return id;
    });
  }

  /// Fills the rate of a pending quotation from the Pending tab; one that
  /// already has a rate is left alone. Throws
  /// [InvalidRateException] or [VendorRequiredException].
  Future<void> fillRate(
    String id, {
    required String? vendorId,
    required int ratePaise,
    required bool gstIncluded,
  }) async {
    _checkRate(ratePaise, vendorId);
    final now = clock().millisecondsSinceEpoch;
    await _db.update(
      'quotations',
      {
        'vendor_id': vendorId,
        'rate_paise': ratePaise,
        'gst_included': gstIncluded ? 1 : 0,
        'rate_filled_at': now,
        'updated_at': now,
      },
      where: "id = ? AND rate_paise IS NULL AND material_id IS NOT NULL AND pricing_method = 'unit' AND quantity > 0 AND unit IS NOT NULL",
      whereArgs: [id],
    );
  }

  Future<void> delete(String id, {AttachmentRepository? attachments}) async {
    if (attachments != null) {
      return attachments.deleteOwner(AttachmentOwner.quotation, id);
    }
    await _db.rawDelete(
      'DELETE FROM quotations WHERE id = ? AND NOT EXISTS (SELECT 1 FROM attachments WHERE owner_type = ? AND owner_id = ?)',
      [id, AttachmentOwner.quotation.type, id],
    );
  }

  /// [siteId]'s quotations on [date], in the order they were saved.
  Future<List<QuotationEntry>> forDay(String siteId, LocalDate date) =>
      inRange(DateRange(date, date), siteId: siteId);

  /// Quotations dated in [range], on [siteId] or every site, by date and
  /// then the order they were saved.
  Future<List<QuotationEntry>> inRange(
    DateRange range, {
    String? siteId,
  }) async {
    final (where, args) = rangeWhere('q', range, siteId);
    final rows = await _db.rawQuery(
      '$_select WHERE $where ORDER BY q.log_date, q.created_at, q.rowid',
      args,
    );
    return rows.map(_entry).toList();
  }

  /// Every pending quotation of every site, archived ones included, grouped
  /// by site: the site with the oldest pending quotation first, each
  /// group's rows oldest first.
  Future<List<PendingSiteGroup>> pending() async {
    final rows = await _db.rawQuery(
      '$_select WHERE q.rate_paise IS NULL ORDER BY q.log_date, q.created_at, q.rowid',
    );
    // Rows are oldest first, so each site's first row orders the groups.
    final groups = <String, PendingSiteGroup>{};
    for (final row in rows) {
      final siteId = row['site_id']! as String;
      groups
          .putIfAbsent(
            siteId,
            () => PendingSiteGroup(
              siteId: siteId,
              siteName: row['site_name']! as String,
              archived: row['site_archived'] == 1,
              entries: [],
            ),
          )
          .entries
          .add(_entry(row));
    }
    return groups.values.toList();
  }

  static QuotationEntry _entry(Map<String, Object?> row) => QuotationEntry(
    quotation: Quotation.fromRow(row),
    materialName: row['material_name'] as String? ?? '',
    contractorName: row['contractor_name'] as String?,
    workCategoryName: row['work_category_name'] as String?,
    vendorName: row['vendor_name'] as String?,
  );

  static Map<String, Object?> _columns(QuotationDraft draft) {
    final labour = draft.workCategoryId != null;
    if (labour == (draft.materialId != null)) {
      throw ArgumentError('Select one quotation category');
    }
    if (labour ? draft.vendorId != null : draft.contractorId != null) {
      throw ArgumentError('Party does not match category');
    }
    final method = draft.pricingMethod;
    if (!labour && method != null && method != PricingMethod.unit) {
      throw ArgumentError('Materials require unit pricing');
    }
    if (labour ? blankToNull(draft.spec) != null : blankToNull(draft.description) != null) {
      throw ArgumentError('Use a specification for materials and a description for labour');
    }
    final quantity = method == PricingMethod.lumpSum ? null : draft.quantity;
    final unit = switch (method) {
      PricingMethod.day => 'day',
      PricingMethod.lumpSum => null,
      _ => blankToNull(draft.unit),
    };
    if (quantity != null && (!quantity.isFinite || quantity <= 0)) {
      throw InvalidQuantityException(quantity);
    }
    final rate = draft.ratePaise;
    if (rate != null) {
      if (method == null ||
          (method != PricingMethod.lumpSum &&
              (quantity == null || unit == null))) {
        throw ArgumentError(
          'Complete the pricing details before setting a rate',
        );
      }
      if (labour && draft.contractorId == null) {
        throw ArgumentError('A labour rate requires a contractor');
      }
      _checkRate(rate, labour ? draft.contractorId : draft.vendorId);
    }
    return {
      'site_id': draft.siteId,
      'log_date': '${draft.date}',
      'material_id': draft.materialId,
      'quantity': quantity,
      'unit': unit,
      'work_category_id': draft.workCategoryId,
      'contractor_id': draft.contractorId,
      'description': blankToNull(draft.description),
      'pricing_method': method?.name,
      'spec': blankToNull(draft.spec),
      'vendor_id': draft.vendorId,
      'rate_paise': rate,
      'gst_included': rate == null ? null : (draft.gstIncluded ? 1 : 0),
      'remarks': blankToNull(draft.remarks),
    };
  }

  /// A rate is above zero and comes from a vendor.
  static void _checkRate(int ratePaise, String? vendorId) {
    if (ratePaise <= 0) {
      throw InvalidRateException(ratePaise);
    }
    if (vendorId == null) {
      throw const VendorRequiredException();
    }
  }
}
