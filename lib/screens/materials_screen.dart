import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/materials_repository.dart';
import '../data/materials_state.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/building_material.dart';
import '../utils/names.dart';
import '../widgets/chips_editor.dart';
import '../widgets/pick_list_form.dart';
import 'pick_list_screen.dart';

/// Manage > Materials: add, edit, archive, reorder. Each row shows the
/// default unit and the size / grade chips.
class MaterialsScreen extends StatelessWidget {
  const MaterialsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PickListScreen<BuildingMaterial>(
      provider: materialsProvider,
      title: l10n.manageMaterials,
      addLabel: l10n.addMaterialItem,
      emptyMessage: l10n.materialsEmpty,
      subtitleOf: (m) => m.specs.isEmpty
          ? l10n.materialSummary(m.defaultUnit)
          : l10n.materialSummaryWithSizes(m.defaultUnit, m.specs.join(', ')),
      editor: (material) => MaterialEditScreen(material: material),
    );
  }
}

/// Add a material ([material] null) or edit one: name, units with the
/// default picked, and size / grade chips. Adding pops with the new
/// [BuildingMaterial].
class MaterialEditScreen extends ConsumerStatefulWidget {
  const MaterialEditScreen({super.key, this.material});

  static const unitsGroup = 'units';
  static const sizesGroup = 'sizes';

  final BuildingMaterial? material;

  @override
  ConsumerState<MaterialEditScreen> createState() => _MaterialEditScreenState();
}

class _MaterialEditScreenState extends ConsumerState<MaterialEditScreen> {
  late var _units = widget.material?.units ?? const <String>[];
  late var _specs = widget.material?.specs ?? const <String>[];
  late String? _defaultUnit = widget.material?.defaultUnit;
  final _unitInput = TextEditingController();
  final _sizeInput = TextEditingController();
  bool _showUnitsError = false;

  @override
  void dispose() {
    _unitInput.dispose();
    _sizeInput.dispose();
    super.dispose();
  }

  void _setUnits(List<String> units) {
    setState(() {
      _units = units;
      _showUnitsError = false;
      if (!units.contains(_defaultUnit)) _defaultUnit = units.firstOrNull;
    });
  }

  Future<void> _save(String name) async {
    final notifier = ref.read(materialsProvider.notifier);
    final material = widget.material;
    // A chip typed but not added counts, so Save never drops it.
    final units = tidyChips([..._units, _unitInput.text]);
    final specs = tidyChips([..._specs, _sizeInput.text]);
    final defaultUnit = _defaultUnit ?? units.firstOrNull ?? '';
    // A new material goes back to the caller, so an entry can log it.
    BuildingMaterial? added;
    try {
      if (material == null) {
        added = await notifier.add(name: name, defaultUnit: defaultUnit, units: units, specs: specs);
      } else {
        await notifier.edit(material.id, name: name, defaultUnit: defaultUnit, units: units, specs: specs);
      }
    } on NoUnitsException {
      setState(() => _showUnitsError = true);
      return;
    }
    if (mounted) Navigator.pop(context, added);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final material = widget.material;
    return PickListEditScreen<BuildingMaterial>(
      provider: materialsProvider,
      item: material,
      title: material == null ? l10n.addMaterialItem : l10n.editMaterial,
      form: PickListForm(
        nameLabel: l10n.materialNameLabel,
        nameTaken: l10n.materialNameTaken,
        initialName: material?.name ?? '',
        onSave: _save,
        fields: [
          ChipsEditor(
            group: MaterialEditScreen.unitsGroup,
            label: l10n.unitsLabel,
            helperText: l10n.unitsHelp,
            inputLabel: l10n.addUnitLabel,
            errorText: _showUnitsError ? l10n.unitsRequired : null,
            values: _units,
            controller: _unitInput,
            onChanged: _setUnits,
            selected: _defaultUnit,
            allowRemoveSelected: material?.isBuiltin != true,
            onSelect: (unit) => setState(() => _defaultUnit = unit),
          ),
          ChipsEditor(
            group: MaterialEditScreen.sizesGroup,
            label: l10n.sizesLabel,
            inputLabel: l10n.addSizeLabel,
            values: _specs,
            controller: _sizeInput,
            onChanged: (specs) => setState(() => _specs = specs),
          ),
        ],
      ),
    );
  }
}
