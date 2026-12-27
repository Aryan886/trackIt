import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/entry_refresh.dart';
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
  const QuotationNeed({required this.date, required this.quantity, required this.unit, this.spec});

  final LocalDate date;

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

/// A quotation's fields: quantity, unit, size, vendor, remarks, then the
/// rate (locked until a vendor is picked) and "incl. GST". Adding offers
/// Skip, which saves it pending, and Save + add another vendor. With
/// [entry] it edits that quotation, its date, site and material included;
/// a blank rate there makes it pending.
///
/// Pops with a [QuotationFormResult] once saved.
class QuotationForm extends ConsumerStatefulWidget {
  const QuotationForm({
    super.key,
    required this.siteId,
    required this.date,
    required this.material,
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
  final BuildingMaterial material;
  final QuotationEntry? entry;

  /// Prefills a new quotation after Save + add another vendor.
  final QuotationNeed? need;

  /// Opens the add sheet for [material].
  static Future<QuotationFormResult?> showSheet(
    BuildContext context, {
    required String siteId,
    required LocalDate date,
    required BuildingMaterial material,
    QuotationNeed? need,
  }) {
    return showFormSheet(context, QuotationForm(siteId: siteId, date: date, material: material, need: need));
  }

  @override
  ConsumerState<QuotationForm> createState() => _QuotationFormState();
}

class _QuotationFormState extends ConsumerState<QuotationForm> {
  Quotation? get _quotation => widget.entry?.quotation;
  bool get _editing => widget.entry != null;

  late String _siteId = widget.siteId;
  late LocalDate _date = widget.need?.date ?? widget.date;
  late BuildingMaterial _material = widget.material;
  late String _unit = _quotation?.unit ?? widget.need?.unit ?? widget.material.defaultUnit;
  late String? _vendorId = _quotation?.vendorId;
  late bool _gst = _quotation?.gstIncluded ?? ref.read(lastUsedProvider).gstIncluded;
  late final _quantity = TextEditingController(
    text: switch (_quotation) {
      final q? => editableQuantity(q.quantity),
      null => widget.need?.quantity ?? '',
    },
  );
  late final _spec = TextEditingController(text: _quotation?.spec ?? widget.need?.spec);
  late final _rate = TextEditingController(text: _quotation?.ratePaise == null ? '' : editablePaise(_quotation!.ratePaise!));
  late final _remarks = TextEditingController(text: _quotation?.remarks);
  String? _quantityError;
  String? _rateError;
  bool _saving = false;

  @override
  void dispose() {
    _quantity.dispose();
    _spec.dispose();
    _rate.dispose();
    _remarks.dispose();
    super.dispose();
  }

  void _setVendor(String? id) {
    setState(() {
      _vendorId = id;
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

  Future<void> _pickDate() async {
    final date = await pickLogDate(context, _date, ref.read(todayProvider));
    if (date != null && mounted) setState(() => _date = date);
  }

  /// Saves with the typed rate, or pending when [skip] (or, when editing,
  /// when the rate is blank).
  Future<void> _save({bool skip = false, bool another = false}) async {
    if (_saving) return;
    final l10n = AppLocalizations.of(context);
    final quantity = parseQuantity(_quantity.text);
    final rateText = _rate.text.trim();
    // Adding saves pending only through Skip; editing, a blank rate (or no
    // vendor, which clears the rate) makes it pending again.
    final pending = skip || (_editing && (_vendorId == null || rateText.isEmpty));
    final rate = pending ? null : parsePaise(rateText);
    final rateValid = pending || (rate != null && rate > 0);
    setState(() {
      _quantityError = quantity == null ? l10n.quantityError : null;
      _rateError = rateValid ? null : (_editing ? l10n.rateRequired : l10n.rateError);
    });
    if (quantity == null || !rateValid) return;

    setState(() => _saving = true);
    final draft = QuotationDraft(
      siteId: _siteId,
      date: _date,
      materialId: _material.id,
      quantity: quantity,
      unit: _unit,
      spec: _spec.text,
      vendorId: _vendorId,
      ratePaise: rate,
      gstIncluded: _gst,
      remarks: _remarks.text,
    );
    final repository = ref.read(quotationsRepositoryProvider);
    try {
      if (_quotation case final quotation?) {
        await repository.update(quotation.id, draft);
      } else {
        await repository.add(draft);
      }
      if (rate != null) await ref.read(lastUsedProvider).setGstIncluded(_gst);
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.saveFailed)));
        setState(() => _saving = false);
      }
      return;
    }
    refreshEntries(ref.invalidate);
    ref.read(entrySavedProvider.notifier).saved(EntryKind.quotations, _siteId, _date);
    if (!mounted) return;
    Navigator.pop(
      context,
      another
          ? QuotationFormResult(
              QuotationEntryResult.savedAddAnother,
              QuotationNeed(date: _date, quantity: _quantity.text, unit: _unit, spec: _spec.text),
            )
          : const QuotationFormResult(QuotationEntryResult.saved),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final hasVendor = _vendorId != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_editing)
          ...[
            EntryPlaceFields(
              date: _date,
              siteId: _siteId,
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
        TextField(
          key: QuotationForm.quantityKey,
          controller: _quantity,
          autofocus: !_editing && widget.need == null,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(labelText: l10n.quantityLabel, errorText: _quantityError),
        ),
        const SizedBox(height: AppSpacing.md),
        UnitChips(
          material: _material,
          selected: _unit,
          chipKey: QuotationForm.unitChipKey,
          onSelected: (unit) => setState(() => _unit = unit),
        ),
        const SizedBox(height: AppSpacing.md),
        SpecField(controller: _spec, material: _material, chipKey: QuotationForm.specChipKey),
        const SizedBox(height: AppSpacing.md),
        FieldLabel(l10n.vendorLabel),
        VendorChips(keyPrefix: QuotationForm._prefix, selectedId: _vendorId, onSelected: _setVendor),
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
                enabled: hasVendor,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: l10n.rateLabel(_unit),
                  helperText: hasVendor ? null : l10n.rateNeedsVendor,
                  errorText: _rateError,
                ),
              ),
            ),
            if (!_editing) ...[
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
          onChanged: hasVendor ? (value) => setState(() => _gst = value) : null,
        ),
        const SizedBox(height: AppSpacing.s2xl),
        FilledButton(key: QuotationForm.saveKey, onPressed: _saving ? null : _save, child: Text(l10n.save)),
        if (!_editing) ...[
          const SizedBox(height: AppSpacing.xs),
          OutlinedButton(
            key: QuotationForm.saveAnotherKey,
            onPressed: _saving ? null : () => _save(another: true),
            child: Text(l10n.saveAndAddAnotherVendor),
          ),
        ],
      ],
    );
  }
}
