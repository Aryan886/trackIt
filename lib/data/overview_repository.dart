import 'package:sqflite/sqflite.dart';

import '../models/date_range.dart';
import '../models/entry_kind.dart';
import '../models/local_date.dart';
import '../models/material_log.dart';
import '../models/payment.dart';
import '../models/quotation.dart';
import 'bills_repository.dart';
import 'labour_repository.dart';
import 'material_logs_repository.dart';
import 'payments_repository.dart';
import 'quotations_repository.dart';
import 'work_notes_repository.dart';

/// What the Overview shows: a date range, one site or all (null), one kind
/// or all (null).
class OverviewFilter {
  const OverviewFilter({required this.range, this.siteId, this.kind});

  final DateRange range;
  final String? siteId;
  final EntryKind? kind;

  bool shows(EntryKind kind) => this.kind == null || this.kind == kind;

  OverviewFilter copyWith({DateRange? range, String? Function()? siteId, EntryKind? Function()? kind}) =>
      OverviewFilter(
        range: range ?? this.range,
        siteId: siteId == null ? this.siteId : siteId(),
        kind: kind == null ? this.kind : kind(),
      );

  @override
  bool operator ==(Object other) =>
      other is OverviewFilter && other.range == range && other.siteId == siteId && other.kind == kind;

  @override
  int get hashCode => Object.hash(range, siteId, kind);
}

/// One site's entries on one date, each kind in the order saved.
class OverviewSiteDay {
  OverviewSiteDay({required this.siteId, required this.siteName, required this.archived, required this.date});

  final String siteId;
  final String siteName;
  final bool archived;
  final LocalDate date;
  WorkNote? workNote;
  final List<LabourLine> labour = [];
  final List<MaterialLogEntry> materials = [];
  final List<QuotationEntry> quotations = [];
  final List<Bill> bills = [];
  final List<PaymentEntry> payments = [];
}

/// One date of the Overview: the sites with entries that day, in site order.
class OverviewDay {
  const OverviewDay(this.date, this.sites);

  final LocalDate date;
  final List<OverviewSiteDay> sites;
}

/// Reads every entry a filter matches, for the Overview.
class OverviewRepository {
  OverviewRepository(this._db)
    : _workNotes = WorkNotesRepository(_db),
      _labour = LabourRepository(_db),
      _materials = MaterialLogsRepository(_db),
      _quotations = QuotationsRepository(_db),
      _bills = BillsRepository(_db),
      _payments = PaymentsRepository(_db);

  final Database _db;
  final WorkNotesRepository _workNotes;
  final LabourRepository _labour;
  final MaterialLogsRepository _materials;
  final QuotationsRepository _quotations;
  final BillsRepository _bills;
  final PaymentsRepository _payments;

  /// The entries [filter] matches, by date newest first, then by site in
  /// sort order. Archived sites are included. Dates with no match are left out.
  Future<List<OverviewDay>> load(OverviewFilter filter) async {
    final range = filter.range;
    final siteId = filter.siteId;
    final sites = {
      for (final row in await _db.query('sites', orderBy: 'sort_order, rowid')) row['id']! as String: row,
    };
    final groups = <(LocalDate, String), OverviewSiteDay>{};
    OverviewSiteDay group(LocalDate date, String siteId) => groups.putIfAbsent((date, siteId), () {
      final site = sites[siteId]!;
      return OverviewSiteDay(
        siteId: siteId,
        siteName: site['name']! as String,
        archived: site['archived'] == 1,
        date: date,
      );
    });

    if (filter.shows(EntryKind.workDone)) {
      for (final n in await _workNotes.inRange(range, siteId: siteId)) {
        group(n.date, n.siteId).workNote = n.note;
      }
    }
    if (filter.shows(EntryKind.labour)) {
      for (final l in await _labour.inRange(range, siteId: siteId)) {
        group(l.date, l.siteId).labour.add(l);
      }
    }
    if (filter.shows(EntryKind.materials)) {
      for (final m in await _materials.inRange(range, siteId: siteId)) {
        group(m.log.date, m.log.siteId).materials.add(m);
      }
    }
    if (filter.shows(EntryKind.quotations)) {
      for (final q in await _quotations.inRange(range, siteId: siteId)) {
        group(q.quotation.date, q.quotation.siteId).quotations.add(q);
      }
    }
    if (filter.shows(EntryKind.bills)) {
      for (final b in await _bills.inRange(range, siteId: siteId)) {
        group(b.logDate, b.siteId).bills.add(b);
      }
    }
    if (filter.shows(EntryKind.payments)) {
      for (final p in await _payments.inRange(range, siteId: siteId)) {
        group(p.payment.date, p.payment.siteId).payments.add(p);
      }
    }

    final siteOrder = {for (final (i, id) in sites.keys.indexed) id: i};
    final byDate = <LocalDate, List<OverviewSiteDay>>{};
    for (final g in groups.values) {
      byDate.putIfAbsent(g.date, () => []).add(g);
    }
    final dates = byDate.keys.toList()..sort((a, b) => b.compareTo(a));
    return [
      for (final date in dates)
        OverviewDay(date, byDate[date]!..sort((a, b) => siteOrder[a.siteId]!.compareTo(siteOrder[b.siteId]!))),
    ];
  }
}
