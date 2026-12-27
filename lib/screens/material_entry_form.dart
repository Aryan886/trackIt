import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/day_state.dart';
import '../data/material_logs_repository.dart';
import '../data/materials_state.dart';
import '../data/providers.dart';
import '../data/sites_state.dart';
import '../data/vendors_state.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/attachment.dart';
import '../models/building_material.dart';
import '../models/entry_enums.dart';
import '../models/local_date.dart';
import '../models/material_log.dart';
import '../models/pick_list_item.dart';
import '../models/site.dart';
import '../models/vendor.dart';
import '../services/pickers.dart';
import '../theme/app_theme.dart';
import '../utils/file_types.dart';
import '../utils/quantity.dart';
import '../widgets/log_date_picker.dart';
import '../widgets/material_type.dart';
import 'attachment_viewer_screen.dart';
import 'vendors_screen.dart';

/// How an entry sheet or edit screen closed.
enum MaterialEntryResult { saved, savedAddAnother, deleted }

/// A material entry's fields: type, quantity, unit, size, supplier,
/// remarks and photos. With [entry] it edits that entry and also offers its
/// date, site and material; without, it adds a new entry on [date] at
/// [siteId] and offers Save + add another.
///
/// Pops with a [MaterialEntryResult] once saved.
class MaterialEntryForm extends ConsumerStatefulWidget {
  const MaterialEntryForm({super.key, required this.siteId, required this.date, required this.material, this.entry});

  static const quantityKey = ValueKey('material-quantity');
  static const newVendorKey = ValueKey('material-new-vendor');
  static const addPhotoKey = ValueKey('material-add-photo');
  static const saveKey = ValueKey('material-save');
  static const saveAnotherKey = ValueKey('material-save-another');
  static const siteKey = ValueKey('material-site');
  static ValueKey<String> typeChipKey(MaterialLogType type) => ValueKey('material-type-${type.name}');
  static ValueKey<String> unitChipKey(String unit) => ValueKey('material-unit-$unit');
  static ValueKey<String> specChipKey(String spec) => ValueKey('material-spec-$spec');
  static ValueKey<String> removeSavedPhotoKey(String attachmentId) => ValueKey('material-remove-photo-$attachmentId');

  /// The supplier chip for vendor [id]; null is "None".
  static ValueKey<String> vendorChipKey(String? id) => ValueKey('material-vendor-${id ?? 'none'}');

  final String siteId;
  final LocalDate date;
  final BuildingMaterial material;
  final MaterialLogEntry? entry;

  /// Opens the add sheet for [material].
  static Future<MaterialEntryResult?> showSheet(
    BuildContext context, {
    required String siteId,
    required LocalDate date,
    required BuildingMaterial material,
  }) {
    return showModalBottomSheet<MaterialEntryResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.lg),
          child: MaterialEntryForm(siteId: siteId, date: date, material: material),
        ),
      ),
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
      if (!material.units.contains(_unit)) _unit = material.defaultUnit;
    });
  }

  Future<void> _newVendor() async {
    final vendor = await Navigator.push<Vendor>(context, MaterialPageRoute(builder: (_) => const VendorEditScreen()));
    if (vendor != null && mounted) setState(() => _vendorId = vendor.id);
  }

  Future<void> _addPhotos() async {
    final l10n = AppLocalizations.of(context);
    final pickers = ref.read(photoPickersProvider);
    final picker = await showModalBottomSheet<FilesPicker>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (icon, label, pick) in [
              (Icons.photo_camera_outlined, l10n.photoCamera, pickers.camera),
              (Icons.photo_library_outlined, l10n.photoGallery, pickers.gallery),
              (Icons.folder_outlined, l10n.photoFiles, pickers.files),
            ])
              ListTile(leading: Icon(icon), title: Text(label), onTap: () => Navigator.pop(context, pick)),
          ],
        ),
      ),
    );
    if (picker == null) return;
    try {
      final paths = await picker();
      if (mounted) setState(() => _picked.addAll(paths));
    } on CameraAccessDeniedException {
      _snack(l10n.cameraDenied);
    }
  }

  Future<void> _pickDate() async {
    final date = await pickLogDate(context, _date, ref.read(todayProvider));
    if (date != null && mounted) setState(() => _date = date);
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
        await ref.read(lastUsedProvider).setMaterialType(_type);
      }
    } on Exception {
      _snack(l10n.saveFailed);
      if (mounted) setState(() => _saving = false);
      return;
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
    refreshDay(ref.invalidate);
    if (!_editing && _unit != _material.defaultUnit) ref.invalidate(materialsProvider);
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
    final units = [..._material.units, if (!_material.units.contains(_unit)) _unit];
    final vendors = pickable(ref.watch(vendorsProvider).value ?? const <Vendor>[], keepId: _vendorId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_editing) ..._placeFields(l10n) else Text(_material.name, style: textTheme.titleLarge),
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
        _Label(l10n.unitLabel),
        Wrap(
          spacing: AppSpacing.xs,
          children: [
            for (final unit in units)
              ChoiceChip(
                key: MaterialEntryForm.unitChipKey(unit),
                label: Text(unit),
                selected: unit == _unit,
                onSelected: (_) => setState(() => _unit = unit),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          controller: _spec,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(labelText: l10n.specLabel),
        ),
        if (_material.specs.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs),
          ValueListenableBuilder(
            valueListenable: _spec,
            builder: (context, value, _) => Wrap(
              spacing: AppSpacing.xs,
              children: [
                for (final spec in _material.specs)
                  ChoiceChip(
                    key: MaterialEntryForm.specChipKey(spec),
                    label: Text(spec),
                    selected: value.text.trim() == spec,
                    onSelected: (selected) => _spec.text = selected ? spec : '',
                  ),
              ],
            ),
          ),
        ],
        if (_hasSupplier) ...[
          const SizedBox(height: AppSpacing.md),
          _Label(l10n.supplierLabel),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              ChoiceChip(
                key: MaterialEntryForm.vendorChipKey(null),
                label: Text(l10n.supplierNone),
                selected: _vendorId == null,
                onSelected: (_) => setState(() => _vendorId = null),
              ),
              for (final vendor in vendors)
                ChoiceChip(
                  key: MaterialEntryForm.vendorChipKey(vendor.id),
                  label: Text(vendor.name),
                  selected: vendor.id == _vendorId,
                  onSelected: (_) => setState(() => _vendorId = vendor.id),
                ),
              ActionChip(
                key: MaterialEntryForm.newVendorKey,
                avatar: const Icon(Icons.add, size: 18),
                label: Text(l10n.addVendor),
                onPressed: _newVendor,
              ),
            ],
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
        _Label(l10n.photosLabel),
        _PhotoStrip(
          saved: _savedPhotos,
          removed: _removed,
          picked: _picked,
          onRemoveSaved: (id) => setState(() => _removed.add(id)),
          onRemove: (path) => setState(() => _picked.remove(path)),
          onAdd: _addPhotos,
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

  /// Date, site and material: only when editing, so an entry can move.
  List<Widget> _placeFields(AppLocalizations l10n) {
    final sites = pickable(ref.watch(sitesProvider).value ?? const <Site>[], keepId: _siteId);
    final materials = pickable(ref.watch(materialsProvider).value ?? const <BuildingMaterial>[], keepId: _material.id);
    return [
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.calendar_today_outlined),
        title: Text(l10n.dateLabel),
        subtitle: Text(formatLogDate(context, _date)),
        onTap: _pickDate,
      ),
      DropdownButtonFormField<String>(
        key: MaterialEntryForm.siteKey,
        initialValue: _siteId,
        decoration: InputDecoration(labelText: l10n.siteLabel),
        items: [for (final site in sites) DropdownMenuItem(value: site.id, child: Text(site.name))],
        onChanged: (id) => setState(() => _siteId = id ?? _siteId),
      ),
      const SizedBox(height: AppSpacing.md),
      DropdownButtonFormField<String>(
        initialValue: _material.id,
        decoration: InputDecoration(labelText: l10n.materialLabel),
        items: [for (final material in materials) DropdownMenuItem(value: material.id, child: Text(material.name))],
        onChanged: (id) {
          final material = materials.where((m) => m.id == id).firstOrNull;
          if (material != null) _setMaterial(material);
        },
      ),
    ];
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
    child: Text(text, style: Theme.of(context).textTheme.titleSmall),
  );
}

/// Saved photos (tap to view) and picked ones, each removable until the
/// entry is saved, then the Add photo button.
class _PhotoStrip extends StatelessWidget {
  const _PhotoStrip({
    required this.saved,
    required this.removed,
    required this.picked,
    required this.onRemoveSaved,
    required this.onRemove,
    required this.onAdd,
  });

  final Future<List<Attachment>> saved;

  /// Ids of saved photos marked for removal: hidden here.
  final Set<String> removed;
  final List<String> picked;
  final ValueChanged<String> onRemoveSaved;
  final ValueChanged<String> onRemove;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return FutureBuilder<List<Attachment>>(
      future: saved,
      builder: (context, snapshot) {
        final savedPages = [
          for (final page in snapshot.data ?? const <Attachment>[])
            if (!removed.contains(page.id)) page,
        ];
        return Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final page in savedPages)
              _Removable(
                removeKey: MaterialEntryForm.removeSavedPhotoKey(page.id),
                tooltip: l10n.removePhoto,
                onRemove: () => onRemoveSaved(page.id),
                child: _Thumb(
                  file: page.file,
                  pdf: page.fileType == AttachmentFileType.pdf,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(builder: (_) => AttachmentViewerScreen(attachments: savedPages)),
                  ),
                ),
              ),
            for (final path in picked)
              _Removable(
                tooltip: l10n.removePhoto,
                onRemove: () => onRemove(path),
                child: _Thumb(file: File(path), pdf: attachmentFileTypeFor(path) == AttachmentFileType.pdf),
              ),
            OutlinedButton.icon(
              key: MaterialEntryForm.addPhotoKey,
              onPressed: onAdd,
              icon: const Icon(Icons.add_a_photo_outlined),
              label: Text(l10n.addPhoto),
            ),
          ],
        );
      },
    );
  }
}

/// [child] with a small remove button on its corner.
class _Removable extends StatelessWidget {
  const _Removable({required this.tooltip, required this.onRemove, required this.child, this.removeKey});

  final String tooltip;
  final VoidCallback onRemove;
  final Widget child;
  final Key? removeKey;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          top: -AppSpacing.xs,
          right: -AppSpacing.xs,
          child: IconButton.filled(
            key: removeKey,
            tooltip: tooltip,
            iconSize: 16,
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.close),
            onPressed: onRemove,
          ),
        ),
      ],
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.file, required this.pdf, this.onTap});

  static const size = 64.0;

  final File file;
  final bool pdf;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    Widget placeholder(IconData icon) => ColoredBox(
      color: AppColors.canvasSoft,
      child: Center(child: Icon(icon, color: AppColors.body)),
    );
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.button),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.button),
        child: SizedBox.square(
          dimension: size,
          child: pdf
              ? placeholder(Icons.picture_as_pdf_outlined)
              : Image.file(file, fit: BoxFit.cover, cacheWidth: 192, errorBuilder: (_, _, _) => placeholder(Icons.image_outlined)),
        ),
      ),
    );
  }
}
