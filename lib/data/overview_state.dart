import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/date_range.dart';
import '../models/entry_kind.dart';
import 'contractors_state.dart';
import 'day_state.dart';
import 'materials_state.dart';
import 'overview_repository.dart';
import 'overview_totals.dart';
import 'providers.dart';
import 'sites_state.dart';
import 'trades_state.dart';
import 'vendors_state.dart';

/// The Overview's filter choices. A preset's dates follow today, so This
/// week moves on after midnight; [custom] holds the picked dates.
class OverviewChoice {
  const OverviewChoice({this.preset = RangePreset.thisMonth, this.custom, this.siteId, this.kind});

  final RangePreset preset;
  final DateRange? custom;
  final String? siteId;
  final EntryKind? kind;
}

/// Starts on This month, all sites, all kinds each launch (SPEC Screens 9).
final overviewChoiceProvider = NotifierProvider<OverviewChoiceNotifier, OverviewChoice>(OverviewChoiceNotifier.new);

class OverviewChoiceNotifier extends Notifier<OverviewChoice> {
  @override
  OverviewChoice build() => const OverviewChoice();

  void preset(RangePreset preset) =>
      state = OverviewChoice(preset: preset, siteId: state.siteId, kind: state.kind);

  void custom(DateRange range) =>
      state = OverviewChoice(preset: RangePreset.custom, custom: range, siteId: state.siteId, kind: state.kind);

  void site(String? siteId) =>
      state = OverviewChoice(preset: state.preset, custom: state.custom, siteId: siteId, kind: state.kind);

  void kind(EntryKind? kind) =>
      state = OverviewChoice(preset: state.preset, custom: state.custom, siteId: state.siteId, kind: kind);
}

final overviewFilterProvider = Provider<OverviewFilter>((ref) {
  final choice = ref.watch(overviewChoiceProvider);
  final range = choice.custom ?? DateRange.preset(choice.preset, ref.watch(todayProvider));
  return OverviewFilter(range: range, siteId: choice.siteId, kind: choice.kind);
});

final overviewRepositoryProvider = Provider<OverviewRepository>(
  (ref) => OverviewRepository(ref.watch(databaseProvider)),
);

/// Every entry the filter matches. Reloads when an entry is written (see
/// [refreshDay]) and when a pick list changes, so renames show.
final overviewProvider = FutureProvider<List<OverviewDay>>((ref) {
  ref
    ..watch(sitesProvider)
    ..watch(materialsProvider)
    ..watch(tradesProvider)
    ..watch(contractorsProvider)
    ..watch(vendorsProvider);
  return ref.watch(overviewRepositoryProvider).load(ref.watch(overviewFilterProvider));
});

/// [overviewProvider] without entries waiting on a delete's Undo. Null
/// while loading or failed.
final visibleOverviewProvider = Provider<List<OverviewDay>?>((ref) {
  final days = ref.watch(overviewProvider).value;
  final hidden = ref.watch(hiddenEntriesProvider);
  if (days == null || hidden.isEmpty) return days;
  final visible = <OverviewDay>[];
  for (final day in days) {
    final sites = [
      for (final site in day.sites)
        if (_withoutHidden(site, hidden) case final shown when !_isEmpty(shown)) shown,
    ];
    if (sites.isNotEmpty) visible.add(OverviewDay(day.date, sites));
  }
  return visible;
});

/// The totals of what the Overview shows.
final overviewTotalsProvider = Provider<OverviewTotals?>((ref) {
  final days = ref.watch(visibleOverviewProvider);
  if (days == null) return null;
  return overviewTotals(
    days,
    materialOrder: [for (final m in ref.watch(materialsProvider).value ?? const []) m.id],
    tradeOrder: [for (final t in ref.watch(tradesProvider).value ?? const []) t.id],
  );
});

OverviewSiteDay _withoutHidden(OverviewSiteDay site, Set<String> hidden) {
  final note = site.workNote;
  return OverviewSiteDay(siteId: site.siteId, siteName: site.siteName, archived: site.archived, date: site.date)
    ..workNote = note != null && hidden.contains(note.id) ? null : note
    ..labour.addAll(site.labour)
    ..materials.addAll(site.materials.where((e) => !hidden.contains(e.log.id)))
    ..quotations.addAll(site.quotations.where((e) => !hidden.contains(e.quotation.id)))
    ..bills.addAll(site.bills.where((b) => !hidden.contains(b.id)))
    ..payments.addAll(site.payments.where((e) => !hidden.contains(e.payment.id)));
}

bool _isEmpty(OverviewSiteDay site) =>
    site.workNote == null &&
    site.labour.isEmpty &&
    site.materials.isEmpty &&
    site.quotations.isEmpty &&
    site.bills.isEmpty &&
    site.payments.isEmpty;
