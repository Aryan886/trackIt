import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';

/// Asks a yes / no question. Resolves to true only when [confirmLabel] is tapped.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(AppLocalizations.of(context).cancel),
        ),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(confirmLabel)),
      ],
    ),
  );
  return confirmed ?? false;
}

/// Delete for any pick-list item: an unused item is deleted after a
/// confirm; one that entries use can only be archived, so that is offered
/// instead. Resolves to true when the item was deleted or archived.
Future<bool> confirmDeleteOrArchive(
  BuildContext context, {
  required String name,
  required Future<bool> Function() isUsed,
  required Future<void> Function() delete,
  required Future<void> Function() archive,
}) async {
  final l10n = AppLocalizations.of(context);
  final used = await isUsed();
  if (!context.mounted) return false;
  final confirmed = await showConfirmDialog(
    context,
    title: used ? l10n.itemInUseTitle(name) : l10n.deleteItemTitle(name),
    message: used ? l10n.itemInUseMessage(name) : l10n.deleteItemMessage,
    confirmLabel: used ? l10n.archive : l10n.delete,
  );
  if (!confirmed) return false;
  await (used ? archive() : delete());
  return true;
}
