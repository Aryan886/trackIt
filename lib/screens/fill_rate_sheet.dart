import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/day_state.dart';
import '../data/providers.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/quotation.dart';
import '../theme/app_theme.dart';
import '../utils/money.dart';
import '../utils/quantity.dart';
import '../widgets/vendor_chips.dart';

/// The Pending tab's sheet: pick the vendor, type the rate, set
/// "incl. GST", Save. The quotation keeps its date; the filled time is
/// recorded. Pops true once saved.
class FillRateSheet extends ConsumerStatefulWidget {
  const FillRateSheet({super.key, required this.entry});

  static const _prefix = 'fill';
  static const rateKey = ValueKey('fill-rate');
  static const gstKey = ValueKey('fill-gst');
  static const saveKey = ValueKey('fill-save');
  static ValueKey<String> vendorChipKey(String? id) => VendorChips.chipKey(_prefix, id);

  final QuotationEntry entry;

  static Future<bool?> show(BuildContext context, QuotationEntry entry) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.lg),
          child: FillRateSheet(entry: entry),
        ),
      ),
    );
  }

  @override
  ConsumerState<FillRateSheet> createState() => _FillRateSheetState();
}

class _FillRateSheetState extends ConsumerState<FillRateSheet> {
  Quotation get _quotation => widget.entry.quotation;

  late String? _vendorId = _quotation.vendorId;
  late bool _gst = ref.read(lastUsedProvider).gstIncluded;
  final _rate = TextEditingController();
  String? _vendorError;
  String? _rateError;
  bool _saving = false;

  @override
  void dispose() {
    _rate.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final l10n = AppLocalizations.of(context);
    final vendorId = _vendorId;
    final rate = parsePaise(_rate.text);
    final rateValid = rate != null && rate > 0;
    setState(() {
      _vendorError = vendorId == null ? l10n.vendorRequired : null;
      _rateError = rateValid ? null : l10n.rateRequired;
    });
    if (vendorId == null || !rateValid) return;

    setState(() => _saving = true);
    try {
      await ref.read(quotationsRepositoryProvider).fillRate(
        _quotation.id,
        vendorId: vendorId,
        ratePaise: rate,
        gstIncluded: _gst,
      );
      await ref.read(lastUsedProvider).setGstIncluded(_gst);
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.saveFailed)));
        setState(() => _saving = false);
      }
      return;
    }
    refreshDay(ref.invalidate);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.fillRateTitle, style: textTheme.titleLarge),
        Text(
          l10n.materialRowTitle(widget.entry.materialName, formatQuantity(_quotation.quantity), _quotation.unit),
          style: textTheme.bodyMedium?.copyWith(color: AppColors.body),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(l10n.vendorLabel, style: textTheme.titleSmall),
        const SizedBox(height: AppSpacing.xs),
        VendorChips(
          keyPrefix: FillRateSheet._prefix,
          selectedId: _vendorId,
          onSelected: (id) => setState(() {
            _vendorId = id;
            _vendorError = null;
          }),
        ),
        if (_vendorError case final error?)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xxs),
            child: Text(error, style: textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.error)),
          ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          key: FillRateSheet.rateKey,
          controller: _rate,
          autofocus: _vendorId != null,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: l10n.rateLabel(_quotation.unit), errorText: _rateError),
        ),
        SwitchListTile(
          key: FillRateSheet.gstKey,
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.gstIncluded),
          value: _gst,
          onChanged: (value) => setState(() => _gst = value),
        ),
        const SizedBox(height: AppSpacing.md),
        FilledButton(key: FillRateSheet.saveKey, onPressed: _saving ? null : _save, child: Text(l10n.save)),
      ],
    );
  }
}
