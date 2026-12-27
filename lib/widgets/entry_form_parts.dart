/// Pieces the entry forms share: the bottom-sheet frame, field labels,
/// unit and size chips, and the date / site / material fields of an edit.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/materials_state.dart';
import '../data/sites_state.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/building_material.dart';
import '../models/local_date.dart';
import '../models/pick_list_item.dart';
import '../models/site.dart';
import '../theme/app_theme.dart';
import 'log_date_picker.dart';

/// Opens [child] in a scrolling bottom sheet that rises above the keyboard.
Future<T?> showFormSheet<T>(BuildContext context, Widget child) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.lg),
        child: child,
      ),
    ),
  );
}

/// A small heading above a group of chips.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
    child: Text(text, style: Theme.of(context).textTheme.titleSmall),
  );
}

/// The Unit label and one chip per unit of [material], plus [selected] if
/// it is no longer one of them.
class UnitChips extends StatelessWidget {
  const UnitChips({
    super.key,
    required this.material,
    required this.selected,
    required this.onSelected,
    required this.chipKey,
  });

  final BuildingMaterial material;
  final String selected;
  final ValueChanged<String> onSelected;
  final ValueKey<String> Function(String unit) chipKey;

  @override
  Widget build(BuildContext context) {
    final units = [...material.units, if (!material.units.contains(selected)) selected];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FieldLabel(AppLocalizations.of(context).unitLabel),
        Wrap(
          spacing: AppSpacing.xs,
          children: [
            for (final unit in units)
              ChoiceChip(
                key: chipKey(unit),
                label: Text(unit),
                selected: unit == selected,
                onSelected: (_) => onSelected(unit),
              ),
          ],
        ),
      ],
    );
  }
}

/// The size / grade field with [material]'s quick-pick chips below it.
class SpecField extends StatelessWidget {
  const SpecField({super.key, required this.controller, required this.material, required this.chipKey});

  final TextEditingController controller;
  final BuildingMaterial material;
  final ValueKey<String> Function(String spec) chipKey;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: controller,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(labelText: AppLocalizations.of(context).specLabel),
        ),
        if (material.specs.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs),
          ValueListenableBuilder(
            valueListenable: controller,
            builder: (context, value, _) => Wrap(
              spacing: AppSpacing.xs,
              children: [
                for (final spec in material.specs)
                  ChoiceChip(
                    key: chipKey(spec),
                    label: Text(spec),
                    selected: value.text.trim() == spec,
                    onSelected: (selected) => controller.text = selected ? spec : '',
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Date, site and material of an entry being edited, so it can move.
class EntryPlaceFields extends ConsumerWidget {
  const EntryPlaceFields({
    super.key,
    required this.date,
    required this.siteId,
    required this.material,
    required this.onPickDate,
    required this.onSite,
    required this.onMaterial,
    this.siteKey,
  });

  final LocalDate date;
  final String siteId;
  final BuildingMaterial material;
  final VoidCallback onPickDate;
  final ValueChanged<String> onSite;
  final ValueChanged<BuildingMaterial> onMaterial;
  final Key? siteKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final sites = pickable(ref.watch(sitesProvider).value ?? const <Site>[], keepId: siteId);
    final materials = pickable(ref.watch(materialsProvider).value ?? const <BuildingMaterial>[], keepId: material.id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.calendar_today_outlined),
          title: Text(l10n.dateLabel),
          subtitle: Text(formatLogDate(context, date)),
          onTap: onPickDate,
        ),
        DropdownButtonFormField<String>(
          key: siteKey,
          initialValue: siteId,
          decoration: InputDecoration(labelText: l10n.siteLabel),
          items: [for (final site in sites) DropdownMenuItem(value: site.id, child: Text(site.name))],
          onChanged: (id) {
            if (id != null) onSite(id);
          },
        ),
        const SizedBox(height: AppSpacing.md),
        DropdownButtonFormField<String>(
          initialValue: material.id,
          decoration: InputDecoration(labelText: l10n.materialLabel),
          items: [for (final m in materials) DropdownMenuItem(value: m.id, child: Text(m.name))],
          onChanged: (id) {
            final picked = materials.where((m) => m.id == id).firstOrNull;
            if (picked != null) onMaterial(picked);
          },
        ),
      ],
    );
  }
}

/// A small outlined tag with an icon and a word, so meaning never rests on
/// colour alone. A [width] keeps a column of tags aligned.
class OutlineTag extends StatelessWidget {
  const OutlineTag({super.key, required this.label, required this.icon, this.width});

  final String label;
  final IconData icon;
  final double? width;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: AppSpacing.xxs),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.hairline),
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.ink),
          const SizedBox(width: AppSpacing.xxs),
          Flexible(
            child: Text(label, style: Theme.of(context).textTheme.labelMedium, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}
