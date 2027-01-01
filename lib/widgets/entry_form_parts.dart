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

/// A form's scroll padding: [AppSpacing.lg] at the sides and bottom, plus
/// room for the navigation bar the phone draws over the app's bottom edge,
/// so the last button can always scroll clear of it.
EdgeInsets formScrollPadding(BuildContext context, {double top = AppSpacing.lg}) => EdgeInsets.fromLTRB(
  AppSpacing.lg,
  top,
  AppSpacing.lg,
  AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
);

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
        padding: formScrollPadding(context, top: 0),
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
    this.onAdd,
    this.addedUnit,
    required this.onSelected,
    required this.chipKey,
  });

  final BuildingMaterial material;
  final String selected;
  final VoidCallback? onAdd;
  final String? addedUnit;
  final ValueChanged<String> onSelected;
  final ValueKey<String> Function(String unit) chipKey;

  @override
  Widget build(BuildContext context) {
    final units = {...material.units, ?addedUnit, selected};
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
            if (onAdd != null)
              ActionChip(
                avatar: const Icon(Icons.add, size: 18),
                label: Text(AppLocalizations.of(context).addUnitLabel),
                onPressed: onAdd,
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

/// Date and site of an entry being edited, so it can move.
class EntryPlaceFields extends ConsumerWidget {
  const EntryPlaceFields({
    super.key,
    required this.date,
    required this.siteId,
    required this.onPickDate,
    required this.onSite,
    this.siteKey,
  });

  final LocalDate date;
  final String siteId;
  final VoidCallback onPickDate;
  final ValueChanged<String> onSite;

  final Key? siteKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final sites = pickable(ref.watch(sitesProvider).value ?? const <Site>[], keepId: siteId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LogDateTile(date: date, onTap: onPickDate),
        DropdownButtonFormField<String>(
          key: siteKey,
          initialValue: siteId,
          decoration: InputDecoration(labelText: l10n.siteLabel),
          items: [for (final site in sites) DropdownMenuItem(value: site.id, child: Text(site.name))],
          onChanged: (id) {
            if (id != null) onSite(id);
          },
        ),
      ],
    );
  }
}

/// The material of an entry being edited, so it can change; shown under
/// [EntryPlaceFields].
class MaterialField extends ConsumerWidget {
  const MaterialField({super.key, required this.material, required this.onMaterial});

  final BuildingMaterial material;
  final ValueChanged<BuildingMaterial> onMaterial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final materials = pickable(ref.watch(materialsProvider).value ?? const <BuildingMaterial>[], keepId: material.id);
    return DropdownButtonFormField<String>(
      initialValue: material.id,
      decoration: InputDecoration(labelText: AppLocalizations.of(context).materialLabel),
      items: [for (final m in materials) DropdownMenuItem(value: m.id, child: Text(m.name))],
      onChanged: (id) {
        final picked = materials.where((m) => m.id == id).firstOrNull;
        if (picked != null) onMaterial(picked);
      },
    );
  }
}
