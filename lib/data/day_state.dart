import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;

import '../models/entry_kind.dart';
import '../models/local_date.dart';
import '../models/material_log.dart';
import '../models/quotation.dart';
import 'providers.dart';

/// The day page's date. Starts on today each launch; not remembered.
final selectedDateProvider = NotifierProvider<SelectedDate, LocalDate>(SelectedDate.new);

class SelectedDate extends Notifier<LocalDate> {
  @override
  LocalDate build() => ref.watch(todayProvider);

  void select(LocalDate date) => state = date;
}

final labourCountsProvider =
    FutureProvider.autoDispose.family<Map<String, int>, (String, LocalDate)>(
  (ref, day) => ref.watch(labourRepositoryProvider).counts(day.$1, day.$2),
);

void refreshLabour(ProviderContainer container, String siteId, LocalDate date) {
  container.invalidate(labourCountsProvider((siteId, date)));
  container.invalidate(dayCountsProvider((siteId, date)));
}

/// How many entries of each kind a site has on a date. Entry screens
/// invalidate it after saving.
final dayCountsProvider =
    FutureProvider.family<Map<EntryKind, int>, (String siteId, LocalDate date)>(
  (ref, day) => ref.watch(dayRepositoryProvider).counts(day.$1, day.$2),
);

/// A site's material entries on a date, in the order saved.
final dayMaterialLogsProvider =
    FutureProvider.family<List<MaterialLogEntry>, (String siteId, LocalDate date)>(
  (ref, day) => ref.watch(materialLogsRepositoryProvider).forDay(day.$1, day.$2),
);

/// A site's quotations on a date, in the order saved.
final dayQuotationsProvider =
    FutureProvider.family<List<QuotationEntry>, (String siteId, LocalDate date)>(
  (ref, day) => ref.watch(quotationsRepositoryProvider).forDay(day.$1, day.$2),
);

/// Every pending quotation, grouped by site, for the Pending tab. Its
/// entry count is the tab's badge.
final pendingQuotationsProvider = FutureProvider<List<PendingSiteGroup>>(
  (ref) => ref.watch(quotationsRepositoryProvider).pending(),
);

/// Entries deleted while their Undo snackbar is up: hidden from the day
/// page, still in the database until the snackbar closes.
final hiddenEntriesProvider = NotifierProvider<HiddenEntries, Set<String>>(HiddenEntries.new);

class HiddenEntries extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void hide(String id) => state = {...state, id};

  void show(String id) => state = {...state}..remove(id);
}

/// Reloads everything the day page shows after an entry is written. Pass
/// a ref's or container's `invalidate`.
void refreshDay(void Function(ProviderOrFamily provider) invalidate) {
  invalidate(dayCountsProvider);
  invalidate(dayMaterialLogsProvider);
  invalidate(dayQuotationsProvider);
  invalidate(pendingQuotationsProvider);
}
