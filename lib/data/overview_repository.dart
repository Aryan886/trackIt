import 'package:sqflite/sqflite.dart';

import '../models/date_range.dart';
import '../models/entry_kind.dart';
import '../models/local_date.dart';
import '../models/material_log.dart';
import '../models/payment.dart';
import '../models/quotation.dart';
import '../models/site.dart';
import 'bills_repository.dart';
import 'labour_repository.dart';
import 'material_logs_repository.dart';
import 'payments_repository.dart';
import 'quotations_repository.dart';
import 'sites_repository.dart';
import 'work_notes_repository.dart';

/// What the Overview shows: a date range, one site or all (null), one kind
/// or all (null).
class OverviewFilter {
  const OverviewFilter({required this.range, this.siteId, this.kind});

  final DateRange range;
  final String? siteId;
  final EntryKind? kind;

  bool shows(EntryKind kind) => this.kind == null || this.kind == kind;

  @override
  bool operator ==(Object other) =>
      other is OverviewFilter && other.range == range && other.siteId == siteId && other.kind == kind;

  @override
  int get hashCode => Object.hash(range, siteId, kind);
}

/// One site's entries on one date, each kind in the order saved.
class OverviewSiteDay {
  OverviewSiteDay(this.site, this.date);

  final Site site;
  final LocalDate date;
  WorkNote? workNote;
  final List<LabourLine> labour = [];
  final List<MaterialLogEntry> materials = [];
  final List<QuotationEntry> quotations = [];
  final List<Bill> bills = [];
  final List<PaymentEntry> payments = [];

  bool get isEmpty =>
      workNote == null && labour.isEmpty && materials.isEmpty && quotations.isEmpty && bills.isEmpty && payments.isEmpty;

  /// A copy without the entries whose ids are in [hidden] (waiting on a
  /// delete's Undo). Labour has no Undo of its own, so it is kept.
  OverviewSiteDay without(Set<String> hidden) {
    final note = workNote;
    return OverviewSiteDay(site, date)
      ..workNote = note != null && hidden.contains(note.id) ? null : note
      ..labour.addAll(labour)
      ..materials.addAll(materials.where((e) => !hidden.contains(e.log.id)))
      ..quotations.addAll(quotations.where((e) => !hidden.contains(e.quotation.id)))
      ..bills.addAll(bills.where((b) => !hidden.contains(b.id)))
      ..payments.addAll(payments.where((e) => !hidden.contains(e.payment.id)));
  }
}

/// One date of the Overview: the sites with entries that day, in site order.
class OverviewDay {
  const OverviewDay(this.date, this.sites);

  final LocalDate date;
  final List<OverviewSiteDay> sites;
}

/// Reads every entry a filter matches, for the Overview.
class OverviewRepository {
  OverviewRepository(Database db)
    : _sites = SitesRepository(db),
      _workNotes = WorkNotesRepository(db),
      _labour = LabourRepository(db),
      _materials = MaterialLogsRepository(db),
      _quotations = QuotationsRepository(db),
      _bills = BillsRepository(db),
      _payments = PaymentsRepository(db);

  final SitesRepository _sites;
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
    final sites = {for (final site in await _sites.all()) site.id: site};
    final groups = <(LocalDate, String), OverviewSiteDay>{};
    OverviewSiteDay group(LocalDate date, String siteId) =>
        groups.putIfAbsent((date, siteId), () => OverviewSiteDay(sites[siteId]!, date));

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

    final dates = {for (final (date, _) in groups.keys) date}.toList()..sort((a, b) => b.compareTo(a));
    return [
      for (final date in dates) OverviewDay(date, [for (final id in sites.keys) ?groups[(date, id)]]),
    ];
  }
}
