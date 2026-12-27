import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/materials_state.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/building_material.dart';
import '../models/local_date.dart';
import '../models/pick_list_item.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state.dart';
import 'material_entry_form.dart';
import 'materials_screen.dart';

/// A large button per active material (built-in first, then custom), then
/// New material. Tapping one opens its entry sheet for [date] at [siteId].
class AddMaterialScreen extends ConsumerWidget {
  const AddMaterialScreen({super.key, required this.siteId, required this.date});

  final String siteId;
  final LocalDate date;

  Future<void> _log(BuildContext context, BuildingMaterial material) async {
    final result = await MaterialEntryForm.showSheet(context, siteId: siteId, date: date, material: material);
    if (!context.mounted) return;
    if (result == MaterialEntryResult.saved) {
      Navigator.pop(context);
    } else if (result == MaterialEntryResult.savedAddAnother) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).materialSaved(material.name))));
    }
  }

  Future<void> _newMaterial(BuildContext context) async {
    final material = await Navigator.push<BuildingMaterial>(
      context,
      MaterialPageRoute(builder: (_) => const MaterialEditScreen()),
    );
    if (material != null && context.mounted) await _log(context, material);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.materialGridTitle)),
      body: switch (ref.watch(materialsProvider)) {
        AsyncValue(value: final materials?) => GridView.count(
          crossAxisCount: 3,
          padding: const EdgeInsets.all(AppSpacing.lg),
          mainAxisSpacing: AppSpacing.md,
          crossAxisSpacing: AppSpacing.md,
          children: [
            for (final material in _gridOrder(materials))
              _GridButton(onPressed: () => _log(context, material), child: Text(material.name)),
            _GridButton(
              onPressed: () => _newMaterial(context),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.add, size: AppIconSize.large),
                  Text(l10n.newMaterial),
                ],
              ),
            ),
          ],
        ),
        AsyncError() => const LoadErrorState(),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  /// Active materials, built-in first, each group in the engineer's order.
  static List<BuildingMaterial> _gridOrder(List<BuildingMaterial> materials) {
    final active = pickable(materials);
    return [...active.where((m) => m.isBuiltin), ...active.where((m) => !m.isBuiltin)];
  }
}

class _GridButton extends StatelessWidget {
  const _GridButton({required this.onPressed, required this.child});

  final VoidCallback onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.all(AppSpacing.xs),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
      ),
      onPressed: onPressed,
      child: DefaultTextStyle.merge(textAlign: TextAlign.center, child: child),
    );
  }
}
