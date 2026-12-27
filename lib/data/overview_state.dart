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

  /// Wrap [custom], [siteId] and [kind] in a function so null can be passed.
  OverviewChoice copyWith({
    RangePreset? preset,
    DateRange? Function()? custom,
    String? Function()? siteId,
    EntryKind? Function()? kind,
  }) => OverviewChoice(
    preset: preset ?? this.preset,
    custom: custom == null ? this.custom : custom(),
    siteId: siteId == null ? this.siteId : siteId(),
    kind: kind == null ? this.kind : kind(),
  );
}

/// Starts on This month, all sites, all kinds each launch (SPEC Screens 9).
final overviewChoiceProvider = NotifierProvider<OverviewChoiceNotifier, OverviewChoice>(OverviewChoiceNotifier.new);

class OverviewChoiceNotifier extends Notifier<OverviewChoice> {
  @override
  OverviewChoice build() => const OverviewChoice();

  void preset(RangePreset preset) => state = state.copyWith(preset: preset, custom: () => null);

  void custom(DateRange range) => state = state.copyWith(preset: RangePreset.custom, custom: () => range);

  void site(String? siteId) => state = state.copyWith(siteId: () => siteId);

  void kind(EntryKind? kind) => state = state.copyWith(kind: () => kind);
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
/// `refreshEntries`) and when a pick list changes, so renames show.
final overviewProvider = FutureProvider<List<OverviewDay>>((ref) {
  // The futures change only when a list reloads, not on each loading step.
  ref
    ..watch(sitesProvider.future)
    ..watch(materialsProvider.future)
    ..watch(tradesProvider.future)
    ..watch(contractorsProvider.future)
    ..watch(vendorsProvider.future);
  return ref.watch(overviewRepositoryProvider).load(ref.watch(overviewFilterProvider));
});

/// [overviewProvider] without entries waiting on a delete's Undo. Null
/// while loading or failed.
final visibleOverviewProvider = Provider<List<OverviewDay>?>((ref) {
  final days = ref.watch(overviewProvider).value;
  final hidden = ref.watch(hiddenEntriesProvider);
  if (days == null || hidden.isEmpty) return days;
  return [
    for (final day in days)
      if ([for (final site in day.sites) site.without(hidden)].where((site) => !site.isEmpty).toList()
          case final sites when sites.isNotEmpty)
        OverviewDay(day.date, sites),
  ];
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
