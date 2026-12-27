import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/pick_list_repository.dart';
import '../data/pick_list_state.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/pick_list_item.dart';
import '../theme/app_theme.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/empty_state.dart';
import '../widgets/manage_list.dart';

typedef PickListProvider<T extends PickListItem> =
    AsyncNotifierProvider<PickListNotifier<T, PickListRepository<T>>, List<T>>;

/// A Manage pick list: its items in order with an Add button. Tapping a row
/// opens [editor] for it; Add opens [editor] with null.
class PickListScreen<T extends PickListItem> extends ConsumerWidget {
  const PickListScreen({
    super.key,
    required this.provider,
    required this.title,
    required this.addLabel,
    required this.emptyMessage,
    required this.editor,
    this.subtitleOf,
  });

  final PickListProvider<T> provider;
  final String title;
  final String addLabel;
  final String emptyMessage;
  final Widget Function(T? item) editor;
  final String? Function(T item)? subtitleOf;

  void _openEditor(BuildContext context, [T? item]) {
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => editor(item)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(provider.notifier);
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(context),
        icon: const Icon(Icons.add),
        label: Text(addLabel),
      ),
      body: switch (ref.watch(provider)) {
        AsyncValue(value: final items?) => ManageList<T>(
            items: items,
            idOf: (item) => item.id,
            titleOf: (item) => item.name,
            subtitleOf: subtitleOf,
            isArchived: (item) => item.archived,
            onTap: (item) => _openEditor(context, item),
            onReorder: (ordered) => notifier.reorder([for (final item in ordered) item.id]),
            onUnarchive: (item) => notifier.setArchived(item.id, archived: false),
            emptyMessage: emptyMessage,
          ),
        AsyncError() => const LoadErrorState(),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

/// Adds a pick-list item ([item] null) or edits one with [form], plus
/// Archive and Delete buttons when editing.
class PickListEditScreen<T extends PickListItem> extends ConsumerWidget {
  const PickListEditScreen({
    super.key,
    required this.provider,
    required this.item,
    required this.title,
    required this.form,
  });

  final PickListProvider<T> provider;
  final T? item;
  final String title;
  final Widget form;

  Future<void> _delete(BuildContext context, PickListNotifier<T, PickListRepository<T>> notifier, T item) async {
    final deleted = await confirmDeleteOrArchive(
      context,
      name: item.name,
      isUsed: () => notifier.isUsed(item.id),
      delete: () => notifier.delete(item.id),
      archive: () => notifier.setArchived(item.id, archived: true),
    );
    if (deleted && context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final notifier = ref.read(provider.notifier);
    final item = this.item;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.s2xl) +
            EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
        children: [
          form,
          if (item != null) ...[
            const SizedBox(height: AppSpacing.md),
            OutlinedButton(
              onPressed: () async {
                await notifier.setArchived(item.id, archived: !item.archived);
                if (context.mounted) Navigator.pop(context);
              },
              child: Text(item.archived ? l10n.unarchive : l10n.archive),
            ),
            const SizedBox(height: AppSpacing.md),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              onPressed: () => _delete(context, notifier, item),
              child: Text(l10n.delete),
            ),
          ],
        ],
      ),
    );
  }
}
