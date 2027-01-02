import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/entry_refresh.dart';
import '../data/log_sections.dart';
import '../data/material_logs_repository.dart';
import '../data/materials_state.dart';
import '../data/providers.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/attachment.dart';
import '../models/building_material.dart';
import '../models/entry_enums.dart';
import '../models/entry_kind.dart';
import '../models/local_date.dart';
import '../models/material_log.dart';
import '../theme/app_theme.dart';
import '../utils/names.dart';
import '../utils/quantity.dart';
import '../widgets/entry_form_parts.dart';
import '../widgets/log_date_picker.dart';
import '../widgets/material_type.dart';
import '../widgets/photo_strip.dart';
import '../widgets/vendor_chips.dart';

/// How an entry sheet or edit screen closed.
enum MaterialEntryResult { saved, savedAddAnother, deleted }

/// A material entry's fields: type, quantity, unit, size, supplier,
/// remarks and photos. With [entry] it edits that entry and also offers its
/// date, site and material; without, it adds a new entry at [siteId] on
/// [date], which the engineer can change ([onDateChanged] hears it), and
/// offers Save + add another.
///
/// Pops with a [MaterialEntryResult] once saved.
class MaterialEntryForm extends ConsumerStatefulWidget {
  const MaterialEntryForm({
    super.key,
    required this.siteId,
    required this.date,
    required this.material,
    this.entry,
    this.onDateChanged,
  });

  static const quantityKey = ValueKey('material-quantity');
  static const _prefix = 'material';
  static final newVendorKey = VendorChips.newVendorKey(_prefix);
  static const addPhotoKey = ValueKey('material-add-photo');
  static const saveKey = ValueKey('material-save');
  static const saveAnotherKey = ValueKey('material-save-another');
  static const siteKey = ValueKey('material-site');
  static ValueKey<String> typeChipKey(MaterialLogType type) => ValueKey('material-type-${type.name}');
  static ValueKey<String> unitChipKey(String unit) => ValueKey('material-unit-$unit');
  static ValueKey<String> specChipKey(String spec) => ValueKey('material-spec-$spec');
  static ValueKey<String> removeSavedPhotoKey(String attachmentId) => ValueKey('material-remove-photo-$attachmentId');

  /// The supplier chip for vendor [id]; null is "None".
  static ValueKey<String> vendorChipKey(String? id) => VendorChips.chipKey(_prefix, id);

  final String siteId;
  final LocalDate date;
  final BuildingMaterial material;
  final MaterialLogEntry? entry;
  final ValueChanged<LocalDate>? onDateChanged;

  /// Opens the add sheet for [material].
  static Future<MaterialEntryResult?> showSheet(
    BuildContext context, {
    required String siteId,
    required LocalDate date,
    required BuildingMaterial material,
    ValueChanged<LocalDate>? onDateChanged,
  }) {
    return showFormSheet(
      context,
      MaterialEntryForm(siteId: siteId, date: date, material: material, onDateChanged: onDateChanged),
    );
  }

  @override
  ConsumerState<MaterialEntryForm> createState() => _MaterialEntryFormState();
}

class _MaterialEntryFormState extends ConsumerState<MaterialEntryForm> {
  MaterialLog? get _log => widget.entry?.log;
  bool get _editing => widget.entry != null;

  late String _siteId = widget.siteId;
  late LocalDate _date = widget.date;
  late BuildingMaterial _material = widget.material;
  late MaterialLogType _type = _log?.type ?? ref.read(lastUsedProvider).materialType ?? MaterialLogType.received;
  late String _unit = _log?.unit ?? widget.material.defaultUnit;
  late String? _vendorId = _log?.vendorId;
  late final _quantity = TextEditingController(text: _log == null ? '' : editableQuantity(_log!.quantity));
  late final _spec = TextEditingController(text: _log?.spec);
  late final _remarks = TextEditingController(text: _log?.remarks);
  late final Future<List<Attachment>> _savedPhotos = _editing
      ? ref.read(attachmentRepositoryProvider.future).then((r) => r.list(AttachmentOwner.materialLog, _log!.id))
      : Future.value(const []);
  final _picked = <String>[];

  /// Saved photos to remove when the edit is saved.
  final _removed = <String>{};
  String? _quantityError;
  bool _saving = false;
  bool _makeDefault = false;
  String? _addedUnit;

  void _selectUnit(String unit) {
    if (_unit == unit) return;
    setState(() {
      _unit = unit;
      _makeDefault = false;
    });
  }

  Future<void> _addUnit() async {
    final labels = AppLocalizations.of(context);
    var input = '';
    final unit = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, updateDialog) => AlertDialog(
          title: Text(labels.addUnitLabel),
          content: TextField(
            autofocus: true,
            decoration: InputDecoration(labelText: labels.unitLabel),
            onChanged: (text) => updateDialog(() => input = tidyName(text)),
            onSubmitted: (_) {
              if (input.isNotEmpty) Navigator.pop(context, input);
            },
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text(labels.cancel)),
            FilledButton(
              onPressed: input.isEmpty ? null : () => Navigator.pop(context, input),
              child: Text(labels.addChip),
            ),
          ],
        ),
      ),
    );
    if (!mounted || unit == null) return;
    final existing = _material.units.where((value) => nameKey(value) == nameKey(unit)).firstOrNull;
    if (existing == null) _addedUnit = unit;
    _selectUnit(existing ?? unit);
  }

  @override
  void dispose() {
    _quantity.dispose();
    _spec.dispose();
    _remarks.dispose();
    super.dispose();
  }

  bool get _hasSupplier => _type != MaterialLogType.used;

  void _setMaterial(BuildingMaterial material) {
    setState(() {
      _material = material;
      _addedUnit = null;
      _makeDefault = false;
      if (!material.units.contains(_unit)) _unit = material.defaultUnit;
    });
  }

  Future<void> _pickDate() async {
    final date = await pickLogDate(context, _date, ref.read(todayProvider));
    if (date == null || !mounted) return;
    setState(() => _date = date);
    widget.onDateChanged?.call(date);
  }

  Future<void> _save({bool another = false}) async {
    if (_saving) return;
    final l10n = AppLocalizations.of(context);
    final quantity = parseQuantity(_quantity.text);
    if (quantity == null) {
      setState(() => _quantityError = l10n.quantityError);
      return;
    }
    setState(() {
      _saving = true;
      _quantityError = null;
    });
    final draft = MaterialLogDraft(
      siteId: _siteId,
      date: _date,
      type: _type,
      materialId: _material.id,
      quantity: quantity,
      unit: _unit,
      addUnit: _addedUnit == _unit,
      makeDefault: _makeDefault,
      spec: _spec.text,
      vendorId: _vendorId,
      remarks: _remarks.text,
    );
    final repository = ref.read(materialLogsRepositoryProvider);
    final String id;
    try {
      if (_log case final log?) {
        id = log.id;
        await repository.update(id, draft);
      } else {
        id = await repository.add(draft);
      }
    } catch (error) {
      debugPrint('Saving material entry failed: $error');
      _snack(l10n.saveFailed);
      if (mounted) setState(() => _saving = false);
      return;
    }
    if (!_editing && mounted) {
      try {
        await ref.read(lastUsedProvider).setMaterialType(draft.type);
      } catch (error) {
        debugPrint('Remembering material type failed: $error');
      }
    }
    if (_picked.isNotEmpty || _removed.isNotEmpty) {
      try {
        final attachments = await ref.read(attachmentRepositoryProvider.future);
        for (final attachmentId in _removed) {
          await attachments.remove(attachmentId);
        }
        await attachments.add(AttachmentOwner.materialLog, id, _picked);
      } on Object catch (error) {
        debugPrint('Could not attach photos to $id: $error');
        _snack(l10n.photosFailed);
      }
    }
    refreshEntries(ref.invalidate);
    ref.read(entrySavedProvider.notifier).saved(EntryKind.materials, _siteId, _date);
    if (draft.addUnit || draft.makeDefault || (!_editing && _material.isBuiltin && _unit != _material.defaultUnit)) {
      ref.invalidate(materialsProvider);
    }
    if (mounted) {
      Navigator.pop(context, another ? MaterialEntryResult.savedAddAnother : MaterialEntryResult.saved);
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_editing)
          ...[
            EntryPlaceFields(
              date: _date,
              siteId: _siteId,
              siteKey: MaterialEntryForm.siteKey,
              onPickDate: _pickDate,
              onSite: (id) => setState(() => _siteId = id),
            ),
            const SizedBox(height: AppSpacing.md),
            MaterialField(material: _material, onMaterial: _setMaterial),
          ]
        else ...[
          Text(_material.name, style: textTheme.titleLarge),
          LogDateTile(date: _date, onTap: _pickDate),
        ],
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.xs,
          children: [
            for (final type in MaterialLogType.values)
              ChoiceChip(
                key: MaterialEntryForm.typeChipKey(type),
                label: Text(materialTypeLabel(l10n, type)),
                avatar: Icon(materialTypeIcon(type), size: 18),
                showCheckmark: false,
                selected: type == _type,
                onSelected: (_) => setState(() => _type = type),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        TextField(
          key: MaterialEntryForm.quantityKey,
          controller: _quantity,
          autofocus: !_editing,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(labelText: l10n.quantityLabel, errorText: _quantityError),
        ),
        const SizedBox(height: AppSpacing.md),
        UnitChips(
          material: _material,
          selected: _unit,
          chipKey: MaterialEntryForm.unitChipKey,
          addedUnit: _addedUnit,
          onSelected: _selectUnit,
          onAdd: _material.isBuiltin || _saving ? null : _addUnit,
        ),
        if (!_material.isBuiltin && _unit != _material.defaultUnit)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(l10n.makeDefaultUnit),
            value: _makeDefault,
            onChanged: (value) => setState(() => _makeDefault = value ?? false),
          ),
        const SizedBox(height: AppSpacing.md),
        SpecField(controller: _spec, material: _material, chipKey: MaterialEntryForm.specChipKey),
        if (_hasSupplier) ...[
          const SizedBox(height: AppSpacing.md),
          FieldLabel(l10n.supplierLabel),
          VendorChips(
            keyPrefix: MaterialEntryForm._prefix,
            selectedId: _vendorId,
            onSelected: (id) => setState(() => _vendorId = id),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        TextField(
          controller: _remarks,
          minLines: 1,
          maxLines: 3,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(labelText: l10n.remarksLabel, hintText: l10n.remarksHint),
        ),
        const SizedBox(height: AppSpacing.md),
        FieldLabel(l10n.photosLabel),
        PhotoStrip(
          addKey: MaterialEntryForm.addPhotoKey,
          removeKey: MaterialEntryForm.removeSavedPhotoKey,
          saved: _savedPhotos,
          removed: _removed,
          picked: _picked,
          onRemoveSaved: (id) => setState(() => _removed.add(id)),
          onRemove: (index) => setState(() => _picked.removeAt(index)),
          onAdd: (paths) => setState(() => _picked.addAll(paths)),
        ),
        const SizedBox(height: AppSpacing.s2xl),
        FilledButton(key: MaterialEntryForm.saveKey, onPressed: _saving ? null : _save, child: Text(l10n.save)),
        if (!_editing) ...[
          const SizedBox(height: AppSpacing.xs),
          OutlinedButton(
            key: MaterialEntryForm.saveAnotherKey,
            onPressed: _saving ? null : () => _save(another: true),
            child: Text(l10n.saveAndAddAnother),
          ),
        ],
      ],
    );
  }
}
