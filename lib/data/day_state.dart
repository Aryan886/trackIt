import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/entry_kind.dart';
import '../models/local_date.dart';
import 'providers.dart';

/// The day page's date. Starts on today each launch; not remembered.
final selectedDateProvider = NotifierProvider<SelectedDate, LocalDate>(SelectedDate.new);

class SelectedDate extends Notifier<LocalDate> {
  @override
  LocalDate build() => ref.watch(todayProvider);

  void select(LocalDate date) => state = date;
}

/// How many entries of each kind a site has on a date. Entry screens
/// invalidate it after saving.
final dayCountsProvider =
    FutureProvider.family<Map<EntryKind, int>, (String siteId, LocalDate date)>(
  (ref, day) => ref.watch(dayRepositoryProvider).counts(day.$1, day.$2),
);
