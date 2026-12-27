import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/materials_state.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/building_material.dart';
import '../models/pick_list_item.dart';
import '../screens/materials_screen.dart';
import '../theme/app_theme.dart';
import 'empty_state.dart';

/// "Pick a material": a large button per active material (built-in first,
/// then custom), then New material. [onPick] gets the material tapped, or
/// the one just created through New material.
class MaterialGridScreen extends ConsumerWidget {
  const MaterialGridScreen({super.key, required this.onPick});

  final Future<void> Function(BuildContext context, BuildingMaterial material) onPick;

  Future<void> _newMaterial(BuildContext context) async {
    final material = await Navigator.push<BuildingMaterial>(
      context,
      MaterialPageRoute(builder: (_) => const MaterialEditScreen()),
    );
    if (material != null && context.mounted) await onPick(context, material);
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
              _GridButton(onPressed: () => onPick(context, material), child: Text(material.name)),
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
