import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/day_state.dart';
import '../data/entry_refresh.dart';
import '../data/overview_state.dart';
import '../l10n/generated/app_localizations.dart';

/// Deletes entry [id] with Undo instead of a confirm: the entry is hidden at
/// once and [delete] runs only when the snackbar closes without Undo. Any
/// entry kind can use it; [reload] waits for that kind's reloaded day, and
/// the Overview is waited for too, so the entry is shown again only once it
/// is gone (or, if [delete] failed, back).
///
/// Takes the container and messenger rather than a context: the row that
/// started the delete leaves the tree while its entry is hidden.
Future<void> deleteWithUndo({
  required ProviderContainer container,
  required ScaffoldMessengerState messenger,
  required AppLocalizations l10n,
  required String id,
  required Future<void> Function() delete,
  required Future<void> Function() reload,
}) async {
  final hidden = container.read(hiddenEntriesProvider.notifier)..hide(id);
  messenger.hideCurrentSnackBar();
  final closed = await messenger
      .showSnackBar(
        SnackBar(
          content: Text(l10n.entryDeleted),
          persist: false,
          action: SnackBarAction(label: l10n.undo, onPressed: () {}),
        ),
      )
      .closed;
  if (closed == SnackBarClosedReason.action) {
    hidden.show(id);
    return;
  }
  try {
    await delete();
  } on Object catch (error) {
    debugPrint('Could not delete entry $id: $error');
    messenger.showSnackBar(SnackBar(content: Text(l10n.deleteFailed)));
  }
  refreshEntries(container.invalidate);
  try {
    // The Overview lists every kind, so it is waited for here, not per kind.
    await Future.wait([reload(), container.read(overviewProvider.future)]);
  } finally {
    hidden.show(id);
  }
}
