import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/entry_kind.dart';
import '../models/local_date.dart';

/// The Log page's open sections. All start collapsed each launch; a section
/// stays open until tapped closed or the app restarts.
final openSectionsProvider = NotifierProvider<OpenSections, Set<EntryKind>>(OpenSections.new);

class OpenSections extends Notifier<Set<EntryKind>> {
  @override
  Set<EntryKind> build() => const {};

  void toggle(EntryKind kind) =>
      state = state.contains(kind) ? ({...state}..remove(kind)) : {...state, kind};

  void open(EntryKind kind) {
    if (!state.contains(kind)) state = {...state, kind};
  }
}

/// One saved entry, as the Log page hears of it.
class EntrySaved {
  EntrySaved(this.kind, this.siteId, this.date);

  final EntryKind kind;
  final String siteId;
  final LocalDate date;
}

/// The latest entry saved by an entry screen. Each save is a new object, so
/// listeners hear every one, even two alike in a row.
final entrySavedProvider = NotifierProvider<EntrySavedNotifier, EntrySaved?>(EntrySavedNotifier.new);

class EntrySavedNotifier extends Notifier<EntrySaved?> {
  @override
  EntrySaved? build() => null;

  void saved(EntryKind kind, String siteId, LocalDate date) => state = EntrySaved(kind, siteId, date);
}
