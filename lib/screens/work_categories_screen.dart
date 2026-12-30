import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/work_categories.dart';
import '../l10n/generated/app_localizations.dart';
import '../widgets/pick_list_form.dart';
import 'pick_list_screen.dart';

/// Manage > Work categories: add, rename, archive, reorder.
class WorkCategoriesScreen extends StatelessWidget {
  const WorkCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PickListScreen<WorkCategory>(
      provider: workCategoriesProvider,
      title: l10n.workCategories,
      addLabel: l10n.addWorkCategory,
      emptyMessage: l10n.workCategoriesEmpty,
      editor: (category) => WorkCategoryEditScreen(category: category),
    );
  }
}

/// Add a category ([category] null) or edit one.
class WorkCategoryEditScreen extends ConsumerWidget {
  const WorkCategoryEditScreen({super.key, this.category});

  final WorkCategory? category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final notifier = ref.read(workCategoriesProvider.notifier);
    final category = this.category;
    return PickListEditScreen<WorkCategory>(
      provider: workCategoriesProvider,
      item: category,
      title: category == null ? l10n.addWorkCategory : l10n.editWorkCategory,
      form: PickListForm(
        nameLabel: l10n.workCategory,
        nameTaken: l10n.workCategoryTaken,
        initialName: category?.name ?? '',
        onSave: (name) async {
          if (category == null) {
            final created = await notifier.add(name);
            if (context.mounted) Navigator.pop(context, created);
          } else {
            await notifier.edit(category.id, name);
            if (context.mounted) Navigator.pop(context);
          }
        },
      ),
    );
  }
}
