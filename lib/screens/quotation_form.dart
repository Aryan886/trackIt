import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/contractors_state.dart';
import '../data/work_categories.dart';
import '../data/entry_refresh.dart';
import '../models/attachment.dart';
import '../models/contractor.dart';
import '../models/pick_list_item.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/photo_strip.dart';
import 'contractors_screen.dart';
import 'quotation_picker.dart';
import '../data/log_sections.dart';
import '../data/providers.dart';
import '../data/quotations_repository.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/building_material.dart';
import '../models/entry_kind.dart';
import '../models/local_date.dart';
import '../models/quotation.dart';
import '../theme/app_theme.dart';
import '../utils/money.dart';
import '../utils/quantity.dart';
import '../widgets/entry_form_parts.dart';
import '../widgets/log_date_picker.dart';
import '../widgets/vendor_chips.dart';

/// How a quotation sheet or edit screen closed.
enum QuotationEntryResult { saved, savedAddAnother, deleted }

/// What Save + add another vendor carries over to the next quote.
class QuotationNeed {
  const QuotationNeed({
    required this.siteId,
    required this.method,
    this.description,
    required this.date,
    required this.quantity,
    required this.unit,
    this.spec,
  });

  final LocalDate date;

  final String siteId;
  final PricingMethod method;
  final String? description;

  /// The quantity as typed.
  final String quantity;
  final String unit;
  final String? spec;
}

/// What the form popped with; [need] is set after Save + add another vendor.
class QuotationFormResult {
  const QuotationFormResult(this.result, [this.need]);

  final QuotationEntryResult result;
  final QuotationNeed? need;
}

/// Pops with a [QuotationFormResult] once saved.
class QuotationForm extends ConsumerStatefulWidget {
  const QuotationForm({
    super.key,
    required this.siteId,
    required this.date,
    required this.material,
    this.category,
    this.shared = const [],
    this.entry,
    this.need,
  });

  static const _prefix = 'quotation';
  static const quantityKey = ValueKey('quotation-quantity');
  static const rateKey = ValueKey('quotation-rate');
  static const skipKey = ValueKey('quotation-skip');
  static const gstKey = ValueKey('quotation-gst');
  static const saveKey = ValueKey('quotation-save');
  static const saveAnotherKey = ValueKey('quotation-save-another');
  static ValueKey<String> unitChipKey(String unit) => ValueKey('quotation-unit-$unit');
  static ValueKey<String> specChipKey(String spec) => ValueKey('quotation-spec-$spec');
  static ValueKey<String> vendorChipKey(String? id) => VendorChips.chipKey(_prefix, id);

  final String siteId;
  final LocalDate date;
  final BuildingMaterial? material;
  final WorkCategory? category;
  final List<String> shared;
  final QuotationEntry? entry;

  /// Prefills a new quotation after Save + add another vendor.
  final QuotationNeed? need;

  /// Opens the add sheet for [material].
  static Future<QuotationFormResult?> showSheet(
    BuildContext context, {
    required String siteId,
    required LocalDate date,
    required BuildingMaterial? material,
    WorkCategory? category,
    List<String> shared = const [],
    QuotationNeed? need,
  }) {
    return showFormSheet(
      context,
      QuotationForm(siteId: siteId, date: date, material: material, category: category, shared: shared, need: need),
    );
  }

  @override
  ConsumerState<QuotationForm> createState() => _QuotationFormState();
}

class _QuotationFormState extends ConsumerState<QuotationForm> {
  Quotation? get _quotation => widget.entry?.quotation;
  bool get _editing => widget.entry != null;

  late String _siteId = widget.siteId;
  late LocalDate _date = widget.need?.date ?? widget.date;
  late BuildingMaterial? _material = widget.material;
  late String? _categoryId = widget.category?.id ?? _quotation?.workCategoryId;
  late String? _categoryName = widget.category?.name ?? widget.entry?.workCategoryName;
  bool get _labour => _categoryId != null;
  late PricingMethod _method = _quotation?.pricingMethod ?? widget.need?.method ?? PricingMethod.unit;
  late bool _pricingChosen = _quotation?.pricingMethod != null || widget.need != null;
  bool get _lumpSum => _method == PricingMethod.lumpSum;
  late final _description = TextEditingController(text: _quotation?.description ?? widget.need?.description);
  late final _pages = [...widget.shared];
  final _removed = <String>{};
  late final Future<List<Attachment>> _saved = _editing
      ? ref
            .read(attachmentRepositoryProvider.future)
            .then((repository) => repository.list(AttachmentOwner.quotation, _quotation!.id))
      : Future.value(const []);
  late String _unit = _quotation?.unit ?? widget.need?.unit ?? widget.material?.defaultUnit ?? 'sq ft';
  late String? _partyId = _quotation?.contractorId ?? _quotation?.vendorId;
  late bool _gst = _quotation?.gstIncluded ?? ref.read(lastUsedProvider).gstIncluded;
  late final _quantity = TextEditingController(
    text: switch (_quotation?.quantity) {
      final quantity? => editableQuantity(quantity),
      null => widget.need?.quantity ?? '',
    },
  );
  late final _spec = TextEditingController(text: _quotation?.spec ?? widget.need?.spec);
  late final _rate = TextEditingController(
    text: _quotation?.ratePaise == null ? '' : editablePaise(_quotation!.ratePaise!),
  );
  late final _remarks = TextEditingController(text: _quotation?.remarks);
  String? _quantityError;
  String? _rateError;
  bool _saving = false;

  @override
  void dispose() {
    _description.dispose();
    _quantity.dispose();
    _spec.dispose();
    _rate.dispose();
    _remarks.dispose();
    super.dispose();
  }

  void _setParty(String? id) {
    setState(() {
      _partyId = id;
      if (id == null) {
        _rate.clear();
        _rateError = null;
      }
    });
  }

  void _setMaterial(BuildingMaterial material) {
    setState(() {
      _material = material;
      if (!material.units.contains(_unit)) _unit = material.defaultUnit;
    });
  }

  Future<void> _chooseCategory() async {
    final category = await pickWorkCategory(context);
    if (category == null || !mounted) return;
    setState(() {
      _categoryId = category.id;
      _categoryName = category.name;
    });
  }

  Future<void> _changeType() async {
    final labels = AppLocalizations.of(context);
    final confirmed = await showConfirmDialog(
      context,
      title: labels.changeQuotationType,
      message: labels.typeChangeWarning,
      confirmLabel: labels.changeType,
    );
    if (!confirmed || !mounted) return;
    final material = _labour ? await pickQuotationMaterial(context) : null;
    if (!mounted || (_labour && material == null)) return;
    final category = _labour ? null : await pickWorkCategory(context);
    if (!mounted || (!_labour && category == null)) return;
    setState(() {
      _material = material;
      _categoryId = category?.id;
      _categoryName = category?.name;
      _pricingChosen = false;
      _method = PricingMethod.unit;
      _unit = material?.defaultUnit ?? 'sq ft';
      _partyId = null;
      _rate.clear();
      _quantity.clear();
      _spec.clear();
      _description.clear();
      _gst = false;
      _rateError = _quantityError = null;
    });
  }

  void _selectPricing(PricingMethod method) {
    if (method == _method) return;
    setState(() {
      _method = method;
      _pricingChosen = true;
      _unit = method == PricingMethod.day ? 'day' : 'sq ft';
      _quantity.clear();
      _rate.clear();
      _rateError = _quantityError = null;
    });
  }

  Future<void> _pickDate() async {
    final date = await pickLogDate(context, _date, ref.read(todayProvider));
    if (date != null && mounted) setState(() => _date = date);
  }

  /// Saves with the typed rate, or pending when [skip] (or, when editing,
  /// when the rate is blank).
  Future<void> _save({bool skip = false, bool another = false}) async {
    if (_saving) return;
    final l10n = AppLocalizations.of(context);
    final quantity = _lumpSum ? null : parseQuantity(_quantity.text);
    final rateText = _rate.text.trim();
    // Adding saves pending only through Skip; editing, a blank rate (or no
    // vendor, which clears the rate) makes it pending again.
    final pending = skip || (_editing && (_partyId == null || rateText.isEmpty));
    final rate = pending ? null : parsePaise(rateText);
    final quickCapture =
        pending && _quantity.text.trim().isEmpty && (_pages.isNotEmpty || (_editing && _quotation?.quantity == null));
    final quantityValid = _lumpSum || quickCapture || quantity != null;
    final rateValid = pending || (rate != null && rate > 0);
    setState(() {
      _quantityError = quantityValid ? null : l10n.quantityError;
      _rateError = rateValid ? null : (_editing ? l10n.rateRequired : l10n.rateError);
    });
    if (!quantityValid || !rateValid) return;

    setState(() => _saving = true);
    final draft = QuotationDraft(
      siteId: _siteId,
      date: _date,
      materialId: _material?.id,
      workCategoryId: _categoryId,
      description: _labour ? _description.text : null,
      contractorId: _labour ? _partyId : null,
      pricingMethod: quickCapture && _labour && !_pricingChosen ? null : _method,
      quantity: quantity,
      unit: _lumpSum || (quickCapture && !_pricingChosen) ? null : _unit,
      spec: _labour ? null : _spec.text,
      vendorId: _labour ? null : _partyId,
      ratePaise: rate,
      gstIncluded: _gst,
      remarks: _remarks.text,
    );
    final repository = ref.read(quotationsRepositoryProvider);
    try {
      final attachments = _pages.isEmpty && _removed.isEmpty
          ? null
          : await ref.read(attachmentRepositoryProvider.future);
      if (!mounted) return;
      if (_quotation case final quotation?) {
        await repository.update(quotation.id, draft, attachments: attachments, pages: _pages, removed: _removed);
      } else {
        await repository.add(draft, attachments: attachments, pages: _pages);
      }
    } catch (error, stack) {
      debugPrint('Saving quotation failed: $error\n$stack');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.saveFailed)));
        setState(() => _saving = false);
      }
      return;
    }
    if (!mounted) return;
    if (rate != null) {
      try {
        await ref.read(lastUsedProvider).setGstIncluded(_gst);
      } catch (error) {
        debugPrint('Saving GST preference failed: $error');
      }
    }
    if (!mounted) return;
    refreshEntries(ref.invalidate);
    ref.read(entrySavedProvider.notifier).saved(EntryKind.quotations, _siteId, _date);
    if (!mounted) return;
    Navigator.pop(
      context,
      another
          ? QuotationFormResult(
              QuotationEntryResult.savedAddAnother,
              QuotationNeed(
                siteId: _siteId,
                method: _method,
                description: _description.text,
                date: _date,
                quantity: _quantity.text,
                unit: _unit,
                spec: _spec.text,
              ),
            )
          : const QuotationFormResult(QuotationEntryResult.saved),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final hasParty = _partyId != null;
    return PopScope(
      canPop: !_saving,
      child: AbsorbPointer(
        absorbing: _saving,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_editing || widget.shared.isNotEmpty)
              EntryPlaceFields(
                date: _date,
                siteId: _siteId,
                onPickDate: _pickDate,
                onSite: (id) => setState(() => _siteId = id),
              )
            else
              LogDateTile(date: _date, onTap: _pickDate),
            if (_editing)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(_labour ? l10n.labourQuotationType : l10n.materialQuotationType),
                trailing: TextButton(onPressed: _changeType, child: Text(l10n.changeType)),
              ),
            if (_editing && !_labour)
              MaterialField(material: _material!, onMaterial: _setMaterial)
            else if (_editing)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(_categoryName!),
                trailing: const Icon(Icons.expand_more),
                onTap: _chooseCategory,
              )
            else
              Text(_categoryName ?? _material!.name, style: textTheme.titleLarge),
            const SizedBox(height: AppSpacing.md),
            PhotoStrip(
              saved: _saved,
              removed: _removed,
              picked: _pages,
              onAdd: (paths) => setState(() => _pages.addAll(paths)),
              onRemove: (index) => setState(() => _pages.removeAt(index)),
              onRemoveSaved: (id) => setState(() => _removed.add(id)),
            ),
            if (!_editing && _pages.isNotEmpty)
              OutlinedButton(onPressed: _saving ? null : () => _save(skip: true), child: Text(l10n.savePendingQuote)),
            const SizedBox(height: AppSpacing.md),
            if (_labour) ...[
              TextField(
                controller: _description,
                decoration: InputDecoration(labelText: l10n.workDescription),
              ),
              const SizedBox(height: AppSpacing.md),
              FieldLabel(l10n.pricingMethod),
              Wrap(
                spacing: AppSpacing.xs,
                children: [
                  for (final (method, label) in [
                    (PricingMethod.unit, l10n.perUnit),
                    (PricingMethod.day, l10n.perDay),
                    (PricingMethod.lumpSum, l10n.lumpSum),
                  ])
                    ChoiceChip(
                      label: Text(label),
                      selected: _method == method,
                      onSelected: (_) => _selectPricing(method),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (!_lumpSum) ...[
              TextField(
                key: QuotationForm.quantityKey,
                controller: _quantity,
                autofocus: !_editing && !_labour && widget.shared.isEmpty && widget.need == null,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: l10n.quantityLabel, errorText: _quantityError),
              ),
              const SizedBox(height: AppSpacing.md),
              if (_labour && _method == PricingMethod.unit)
                Wrap(
                  spacing: AppSpacing.xs,
                  children: [
                    for (final unit in ['sq ft', 'cu ft', 'running ft', 'sq m', 'cu m', 'nos', 'kg', 'tonne'])
                      ChoiceChip(
                        label: Text(unit),
                        selected: unit == _unit,
                        onSelected: (_) => setState(() => _unit = unit),
                      ),
                  ],
                ),
            ],
            if (!_labour) ...[
              UnitChips(
                material: _material!,
                selected: _unit,
                chipKey: QuotationForm.unitChipKey,
                onSelected: (unit) => setState(() => _unit = unit),
              ),
              const SizedBox(height: AppSpacing.md),
              SpecField(controller: _spec, material: _material!, chipKey: QuotationForm.specChipKey),
              const SizedBox(height: AppSpacing.md),
              FieldLabel(l10n.vendorLabel),
              VendorChips(keyPrefix: QuotationForm._prefix, selectedId: _partyId, onSelected: _setParty),
            ] else ...[
              FieldLabel(l10n.payeeContractor),
              _ContractorChips(selectedId: _partyId, onSelected: _setParty),
            ],
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _remarks,
              minLines: 1,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l10n.remarksLabel),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    key: QuotationForm.rateKey,
                    controller: _rate,
                    enabled: hasParty,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: _lumpSum ? l10n.billAmount : l10n.rateLabel(_unit),
                      helperText: hasParty ? null : (_labour ? l10n.rateNeedsContractor : l10n.rateNeedsVendor),
                      errorText: _rateError,
                    ),
                  ),
                ),
                if (!_editing && _pages.isEmpty) ...[
                  const SizedBox(width: AppSpacing.md),
                  SizedBox(
                    height: 56,
                    child: OutlinedButton(
                      key: QuotationForm.skipKey,
                      onPressed: _saving ? null : () => _save(skip: true),
                      child: Text(l10n.skipRate),
                    ),
                  ),
                ],
              ],
            ),
            SwitchListTile(
              key: QuotationForm.gstKey,
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.gstIncluded),
              value: _gst,
              onChanged: hasParty ? (value) => setState(() => _gst = value) : null,
            ),
            const SizedBox(height: AppSpacing.s2xl),
            FilledButton(key: QuotationForm.saveKey, onPressed: _saving ? null : _save, child: Text(l10n.save)),
            if (!_editing) ...[
              const SizedBox(height: AppSpacing.xs),
              OutlinedButton(
                key: QuotationForm.saveAnotherKey,
                onPressed: _saving ? null : () => _save(another: true),
                child: Text(_labour ? l10n.anotherContractor : l10n.saveAndAddAnotherVendor),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ContractorChips extends ConsumerWidget {
  const _ContractorChips({required this.selectedId, required this.onSelected});
  final String? selectedId;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final labels = AppLocalizations.of(context);
    final state = ref.watch(contractorsProvider);
    if (state.hasError) return Text(labels.loadErrorTitle);
    final contractors = pickable(state.value ?? const <Contractor>[], keepId: selectedId);
    return Wrap(
      spacing: AppSpacing.xs,
      children: [
        ChoiceChip(label: Text(labels.supplierNone), selected: selectedId == null, onSelected: (_) => onSelected(null)),
        for (final contractor in contractors)
          ChoiceChip(
            label: Text(contractor.name),
            selected: selectedId == contractor.id,
            onSelected: (_) => onSelected(contractor.id),
          ),
        ActionChip(
          avatar: const Icon(Icons.add, size: 18),
          label: Text(labels.addContractor),
          onPressed: () async {
            final created = await Navigator.push<Contractor>(
              context,
              MaterialPageRoute(builder: (_) => const ContractorEditScreen()),
            );
            if (created != null && context.mounted) onSelected(created.id);
          },
        ),
      ],
    );
  }
}
