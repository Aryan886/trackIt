import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/app_theme.dart';
import 'confirm_dialog.dart';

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

/// The list every Manage pick list uses (sites, materials, trades,
/// contractors, vendors): active items in order with a drag handle each,
/// then a collapsed "Archived" group whose items can be unarchived.
///
/// It only displays; the screen owning it writes changes through its
/// repository. Tapping a row opens that item's edit form via [onTap].
class ManageList<T> extends StatelessWidget {
  const ManageList({
    super.key,
    required this.items,
    required this.idOf,
    required this.titleOf,
    this.subtitleOf,
    required this.isArchived,
    required this.onTap,
    required this.onReorder,
    required this.onUnarchive,
    required this.emptyMessage,
  });

  static const activeListKey = ValueKey('manage-active');
  static ValueKey<String> rowKey(String id) => ValueKey('manage-row-$id');
  static ValueKey<String> dragHandleKey(String id) => ValueKey('manage-drag-$id');

  /// Every item, in sort order, archived included.
  final List<T> items;
  final String Function(T item) idOf;
  final String Function(T item) titleOf;
  final String? Function(T item)? subtitleOf;
  final bool Function(T item) isArchived;
  final void Function(T item) onTap;

  /// Called with the full new order: active items as dragged, archived after.
  final void Function(List<T> ordered) onReorder;
  final void Function(T item) onUnarchive;

  /// Shown when there are no active items.
  final String emptyMessage;

  void _reorder(List<T> active, List<T> archived, int from, int to) {
    final moved = [...active];
    final item = moved.removeAt(from);
    moved.insert(to, item);
    onReorder([...moved, ...archived]);
  }

  Widget _tile(T item, {Widget? trailing}) {
    final subtitle = subtitleOf?.call(item);
    return ListTile(
      key: rowKey(idOf(item)),
      title: Text(titleOf(item)),
      subtitle: subtitle == null ? null : Text(subtitle),
      trailing: trailing,
      onTap: () => onTap(item),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final active = [for (final item in items) if (!isArchived(item)) item];
    final archived = [for (final item in items) if (isArchived(item)) item];

    return CustomScrollView(
      slivers: [
        if (active.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.s2xl),
              child: Text(emptyMessage, textAlign: TextAlign.center),
            ),
          ),
        SliverReorderableList(
          key: activeListKey,
          itemCount: active.length,
          onReorderItem: (from, to) => _reorder(active, archived, from, to),
          itemBuilder: (context, index) {
            final item = active[index];
            return Material(
              key: ValueKey(idOf(item)),
              color: AppColors.canvas,
              child: _tile(
                item,
                trailing: ReorderableDragStartListener(
                  key: dragHandleKey(idOf(item)),
                  index: index,
                  child: const Padding(
                    padding: EdgeInsets.all(AppSpacing.xs),
                    child: Icon(Icons.drag_handle, color: AppColors.mute),
                  ),
                ),
              ),
            );
          },
        ),
        if (archived.isNotEmpty)
          SliverToBoxAdapter(
            child: ExpansionTile(
              title: Text(l10n.archivedGroup(archived.length)),
              children: [
                for (final item in archived)
                  _tile(
                    item,
                    trailing: TextButton(
                      onPressed: () => onUnarchive(item),
                      child: Text(l10n.unarchive),
                    ),
                  ),
              ],
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.fabClearance)),
      ],
    );
  }
}
