import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/contractors_state.dart';
import '../data/day_state.dart';
import '../data/entry_refresh.dart';
import '../data/log_sections.dart';
import '../data/providers.dart';
import '../data/payments_repository.dart';
import '../data/vendors_state.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/contractor.dart';
import '../models/entry_enums.dart';
import '../models/entry_kind.dart';
import '../models/local_date.dart';
import '../models/payee.dart';
import '../models/payment.dart';
import '../models/pick_list_item.dart';
import '../models/vendor.dart';
import '../theme/app_theme.dart';
import '../utils/money.dart';
import '../utils/names.dart';
import '../widgets/entry_form_parts.dart';
import '../widgets/log_date_picker.dart';
import '../widgets/payment_labels.dart';

/// How a payment sheet or edit screen closed.
enum PaymentEntryResult { saved, deleted }

/// A payment's fields: payee (searching contractors, vendors and earlier
/// typed names, or any typed name), amount, mode chips and notes. With
/// [entry] it edits that payment, its date and site included.
///
/// Pops with a [PaymentEntryResult] once saved.
class PaymentForm extends ConsumerStatefulWidget {
  const PaymentForm({super.key, required this.siteId, required this.date, this.entry});

  static const payeeKey = ValueKey('payment-payee');
  static const amountKey = ValueKey('payment-amount');
  static const notesKey = ValueKey('payment-notes');
  static const saveKey = ValueKey('payment-save');
  static ValueKey<String> modeChipKey(PaymentMode mode) => ValueKey('payment-mode-${mode.name}');
  static ValueKey<String> suggestionKey(Payee payee) => ValueKey(
    'payment-suggestion-${switch (payee) {
      ContractorPayee(:final id) => 'contractor-$id',
      VendorPayee(:final id) => 'vendor-$id',
      NamedPayee(:final name) => 'name-${nameKey(name)}',
    }}',
  );

  final String siteId;
  final LocalDate date;
  final PaymentEntry? entry;

  /// Opens the add sheet.
  static Future<PaymentEntryResult?> showSheet(
    BuildContext context, {
    required String siteId,
    required LocalDate date,
  }) => showFormSheet(context, PaymentForm(siteId: siteId, date: date));

  @override
  ConsumerState<PaymentForm> createState() => _PaymentFormState();
}

/// One row of the payee search.
typedef _PayeeOption = ({Payee payee, String name});

class _PaymentFormState extends ConsumerState<PaymentForm> {
  Payment? get _payment => widget.entry?.payment;
  bool get _editing => _payment != null;

  late String _siteId = widget.siteId;
  late LocalDate _date = widget.date;
  late PaymentMode _mode = _payment?.mode ?? ref.read(lastUsedProvider).paymentMode ?? PaymentMode.cash;

  /// The suggestion last tapped, kept while the field still reads its name.
  late _PayeeOption? _pickedSuggestion = switch (widget.entry) {
    final entry? => (payee: entry.payment.payee, name: entry.payeeName),
    null => null,
  };
  late final _payee = TextEditingController(text: widget.entry?.payeeName);
  late final _amount = TextEditingController(text: _payment == null ? '' : editablePaise(_payment!.amountPaise));
  late final _notes = TextEditingController(text: _payment?.notes);
  final _payeeFocus = FocusNode();
  String? _payeeError;
  String? _amountError;
  bool _saving = false;

  @override
  void dispose() {
    _payee.dispose();
    _amount.dispose();
    _notes.dispose();
    _payeeFocus.dispose();
    super.dispose();
  }

  /// Active contractors and vendors, plus the one being edited if archived.
  (List<Contractor>, List<Vendor>) _pickLists() {
    final keepId = switch (_pickedSuggestion?.payee) {
      ContractorPayee(:final id) || VendorPayee(:final id) => id,
      _ => null,
    };
    return (
      pickable(ref.read(contractorsProvider).value ?? const <Contractor>[], keepId: keepId),
      pickable(ref.read(vendorsProvider).value ?? const <Vendor>[], keepId: keepId),
    );
  }

  Iterable<_PayeeOption> _suggestions(TextEditingValue value) {
    final query = nameKey(value.text);
    if (query.isEmpty) return const [];
    final (contractors, vendors) = _pickLists();
    final listed = {
      for (final item in [...contractors, ...vendors]) nameKey(item.name),
    };
    final typed = ref.read(typedPayeeNamesProvider).value ?? const <String>[];
    return [
      for (final c in contractors) (payee: ContractorPayee(c.id), name: c.name),
      for (final v in vendors) (payee: VendorPayee(v.id), name: v.name),
      // A typed name that is now a contractor or vendor would save as them.
      for (final name in typed)
        if (!listed.contains(nameKey(name))) (payee: NamedPayee(name), name: name),
    ].where((option) => nameKey(option.name).contains(query));
  }

  /// The payee the field stands for, or why there is none.
  PayeeResolution _resolvePayee() {
    // A picked contractor or vendor stands even when its name is shared; a
    // typed name is checked again, as it may now be a contractor or vendor.
    if (_pickedSuggestion case (payee: final Payee payee, :final name)
        when payee is! NamedPayee && nameKey(name) == nameKey(_payee.text)) {
      return payee;
    }
    final (contractors, vendors) = _pickLists();
    return resolvePayee(_payee.text, contractors: contractors, vendors: vendors);
  }

  Future<void> _pickDate() async {
    final date = await pickLogDate(context, _date, ref.read(todayProvider));
    if (date != null && mounted) setState(() => _date = date);
  }

  Future<void> _save() async {
    if (_saving) return;
    final l10n = AppLocalizations.of(context);
    final resolution = _resolvePayee();
    final amount = parsePaise(_amount.text);
    final amountValid = amount != null && amount > 0;
    setState(() {
      _payeeError = switch (resolution) {
        Payee() => null,
        AmbiguousPayee() => l10n.payeeAmbiguous,
        NoPayee() => l10n.payeeRequired,
      };
      _amountError = amountValid ? null : l10n.amountError;
    });
    if (resolution is! Payee || !amountValid) return;

    setState(() => _saving = true);
    final draft = PaymentDraft(
      siteId: _siteId,
      date: _date,
      payee: resolution,
      amountPaise: amount,
      mode: _mode,
      notes: _notes.text,
    );
    final repository = ref.read(paymentsRepositoryProvider);
    try {
      if (_payment case final payment?) {
        await repository.update(payment.id, draft);
      } else {
        await repository.add(draft);
        await ref.read(lastUsedProvider).setPaymentMode(_mode);
      }
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.saveFailed)));
        setState(() => _saving = false);
      }
      return;
    }
    refreshEntries(ref.invalidate);
    ref.read(entrySavedProvider.notifier).saved(EntryKind.payments, _siteId, _date);
    if (mounted) Navigator.pop(context, PaymentEntryResult.saved);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Watched so the suggestions are loaded by the time the engineer types.
    ref
      ..watch(contractorsProvider)
      ..watch(vendorsProvider)
      ..watch(typedPayeeNamesProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_editing)
          EntryPlaceFields(
            date: _date,
            siteId: _siteId,
            onPickDate: _pickDate,
            onSite: (id) => setState(() => _siteId = id),
          )
        else ...[
          Text(l10n.addPayment, style: Theme.of(context).textTheme.titleLarge),
          LogDateTile(date: _date, onTap: _pickDate),
        ],
        const SizedBox(height: AppSpacing.md),
        RawAutocomplete<_PayeeOption>(
          textEditingController: _payee,
          focusNode: _payeeFocus,
          displayStringForOption: (option) => option.name,
          optionsBuilder: _suggestions,
          onSelected: (option) => setState(() {
            _pickedSuggestion = option;
            _payeeError = null;
          }),
          fieldViewBuilder: (context, controller, focusNode, onSubmitted) => TextField(
            key: PaymentForm.payeeKey,
            controller: controller,
            focusNode: focusNode,
            autofocus: !_editing,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(labelText: l10n.payeeLabel, hintText: l10n.payeeHint, errorText: _payeeError),
          ),
          optionsViewBuilder: (context, onSelected, options) =>
              _PayeeSuggestions(options: options, onSelected: onSelected),
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          key: PaymentForm.amountKey,
          controller: _amount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(labelText: l10n.amountLabel, errorText: _amountError),
        ),
        const SizedBox(height: AppSpacing.md),
        FieldLabel(l10n.modeLabel),
        Wrap(
          spacing: AppSpacing.xs,
          children: [
            for (final mode in PaymentMode.values)
              ChoiceChip(
                key: PaymentForm.modeChipKey(mode),
                label: Text(paymentModeLabel(l10n, mode)),
                selected: mode == _mode,
                onSelected: (_) => setState(() => _mode = mode),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          key: PaymentForm.notesKey,
          controller: _notes,
          minLines: 1,
          maxLines: 3,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(labelText: l10n.paymentNotesLabel, hintText: l10n.paymentNotesHint),
        ),
        const SizedBox(height: AppSpacing.s2xl),
        FilledButton(key: PaymentForm.saveKey, onPressed: _saving ? null : _save, child: Text(l10n.save)),
      ],
    );
  }
}

/// The payee search's dropdown: each name with what kind of payee it is.
class _PayeeSuggestions extends StatelessWidget {
  const _PayeeSuggestions({required this.options, required this.onSelected});

  final Iterable<_PayeeOption> options;
  final AutocompleteOnSelected<_PayeeOption> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Align(
      alignment: Alignment.topLeft,
      child: Material(
        elevation: 4,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 240, maxWidth: 360),
          child: ListView(
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            children: [
              for (final option in options)
                ListTile(
                  key: PaymentForm.suggestionKey(option.payee),
                  title: Text(option.name),
                  subtitle: Text(payeeKindLabel(l10n, option.payee) ?? l10n.payeeEarlier),
                  onTap: () => onSelected(option),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
