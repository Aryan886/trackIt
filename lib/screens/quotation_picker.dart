import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/work_categories.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/building_material.dart';
import '../widgets/empty_state.dart';
import 'material_grid_screen.dart';
import 'work_categories_screen.dart';

Future<BuildingMaterial?> pickQuotationMaterial(BuildContext context) => Navigator.push<BuildingMaterial>(
  context,
  MaterialPageRoute(
    builder: (_) => MaterialGridScreen(onPick: (context, material) async => Navigator.pop(context, material)),
  ),
);

Future<WorkCategory?> pickWorkCategory(BuildContext context) =>
    Navigator.push<WorkCategory>(context, MaterialPageRoute(builder: (_) => const _CategoryPicker()));

class _CategoryPicker extends ConsumerWidget {
  const _CategoryPicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final labels = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(labels.workCategory)),
      body: switch (ref.watch(workCategoriesProvider)) {
        AsyncValue(value: final categories?) => ListView(
          children: [
            for (final category in categories)
              if (!category.archived)
                ListTile(
                  title: Text(category.name),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.pop(context, category),
                ),
            ListTile(
              leading: const Icon(Icons.add),
              title: Text(labels.addWorkCategory),
              onTap: () async {
                final created = await Navigator.push<WorkCategory>(
                  context,
                  MaterialPageRoute(builder: (_) => const WorkCategoryEditScreen()),
                );
                if (created != null && context.mounted) Navigator.pop(context, created);
              },
            ),
          ],
        ),
        AsyncError() => const LoadErrorState(),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}
