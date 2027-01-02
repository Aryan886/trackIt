import 'dart:io';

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
import '../models/attachment.dart';
import '../models/contractor.dart';
import '../models/entry_enums.dart';
import '../models/entry_kind.dart';
import '../models/local_date.dart';
import '../models/payee.dart';
import '../models/payment.dart';
import '../models/pick_list_item.dart';
import '../models/vendor.dart';
import '../services/payment_receipt.dart';
import '../theme/app_theme.dart';
import '../utils/money.dart';
import '../utils/names.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/entry_form_parts.dart';
import '../widgets/log_date_picker.dart';
import '../widgets/payment_labels.dart';
import '../widgets/photo_strip.dart';

/// How a payment sheet or edit screen closed.
enum PaymentEntryResult { saved, deleted }

/// A payment's fields: payee (searching contractors, vendors and earlier
/// typed names, or any typed name), amount, mode chips and notes. With
/// [entry] it edits that payment, its date and site included.
///
/// Pops with a [PaymentEntryResult] once saved.
class PaymentForm extends ConsumerStatefulWidget {
  const PaymentForm({super.key, required this.siteId, required this.date, this.entry, this.screenshot});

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
  final String? screenshot;

  /// Opens the add sheet.
  static Future<PaymentEntryResult?> showSheet(
    BuildContext context, {
    required String siteId,
    required LocalDate date,
    String? screenshot,
  }) => showFormSheet(context, PaymentForm(siteId: siteId, date: date, screenshot: screenshot));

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

  late final _upi = TextEditingController(text: _payment?.upiTransactionId);
  Attachment? _original;
  String? _proof;
  bool _removed = false;
  bool _reading = false;
  bool _loadingProof = false;
  bool _loadFailed = false;
  bool _amountEdited = false;
  bool _dateEdited = false;
  bool _upiEdited = false;
  bool _modeEdited = false;
  int _scan = 0;
  ReceiptStatus? _status;
  String? _notice;

  @override
  void initState() {
    super.initState();
    if (_editing) _loadProof();
    if (widget.screenshot case final path?) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _read(path);
      });
    }
  }

  Future<void> _loadProof() async {
    _loadingProof = true;
    try {
      final repository = await ref.read(attachmentRepositoryProvider.future);
      final pages = await repository.list(AttachmentOwner.payment, _payment!.id);
      if (mounted) _original = pages.firstOrNull;
    } catch (error) {
      debugPrint('Loading payment proof failed: ${error.runtimeType}');
      if (mounted) _loadFailed = true;
    } finally {
      if (mounted) setState(() => _loadingProof = false);
    }
  }

  Future<void> _pickProof() async {
    FocusScope.of(context).unfocus();
    final labels = AppLocalizations.of(context);
    try {
      final files = await ref.read(photoPickersProvider).screenshot();
      if (!mounted || files.isEmpty || _saving) return;
      await _read(files.single);
    } catch (error) {
      debugPrint('Selecting payment proof failed: ${error.runtimeType}');
      if (mounted) setState(() => _notice = labels.loadErrorTitle);
    }
  }

  void _removeProof() {
    setState(() {
      _scan++;
      _proof = null;
      _removed = true;
      _reading = false;
      _notice = null;
    });
  }

  Future<void> _read(String path) async {
    final labels = AppLocalizations.of(context);
    final scan = ++_scan;
    setState(() {
      _proof = path;
      _removed = _original != null;
      _reading = true;
      _notice = null;
      _status = ReceiptStatus.unclear;
    });
    try {
      final receipt = await readPaymentReceipt(path);
      if (!mounted || scan != _scan) return;
      _status = receipt.status;
      final today = ref.read(todayProvider);
      final date = receipt.date;
      final amount = receipt.amountPaise;
      final id = receipt.upiId;
      final validDate = date != null && !date.isAfter(today);
      if (!validDate || amount == null) _notice = labels.receiptReview;

      Future<bool> useSuggestion(String label, String current, String suggested, bool protected) async {
        if (!protected) return true;
        if (current == suggested) return false;
        return await showDialog<bool>(
              context: context,
              builder: (context) => SimpleDialog(
                title: Text('${labels.receiptConflict} · $label'),
                children: [
                  ListTile(
                    title: Text(labels.receiptCurrent),
                    subtitle: Text(current.isEmpty ? '—' : current),
                    onTap: () => Navigator.pop(context, false),
                  ),
                  ListTile(
                    title: Text(labels.receiptSuggested),
                    subtitle: Text(suggested),
                    onTap: () => Navigator.pop(context, true),
                  ),
                ],
              ),
            ) ??
            false;
      }

      if (amount != null && parsePaise(_amount.text) != amount) {
        final current = parsePaise(_amount.text);
        final apply = await useSuggestion(
          labels.amountLabel,
          current == null ? _amount.text : formatPaise(current),
          formatPaise(amount),
          _amountEdited || _amount.text.isNotEmpty,
        );
        if (!mounted || scan != _scan) return;
        if (apply) {
          _amount.text = editablePaise(amount);
          _amountError = null;
        }
      }
      if (validDate && date != _date) {
        final apply = await useSuggestion(
          labels.dateLabel,
          formatLogDate(context, _date),
          formatLogDate(context, date),
          _editing || _dateEdited || _date != widget.date,
        );
        if (!mounted || scan != _scan) return;
        if (apply) _date = date;
      }
      if (id != null && id != _upi.text) {
        final apply = await useSuggestion(labels.upiId, _upi.text, id, _upiEdited || _upi.text.isNotEmpty);
        if (!mounted || scan != _scan) return;
        if (apply) _upi.text = id;
      }
      if (_mode != PaymentMode.upi) {
        final apply = await useSuggestion(
          labels.modeLabel,
          paymentModeLabel(labels, _mode),
          paymentModeLabel(labels, PaymentMode.upi),
          _editing || _modeEdited,
        );
        if (!mounted || scan != _scan) return;
        if (apply) _mode = PaymentMode.upi;
      }
    } catch (error) {
      debugPrint('Payment scan failed: ${error.runtimeType}');
      if (mounted && scan == _scan) _notice = labels.receiptFailed;
    } finally {
      if (mounted && scan == _scan) setState(() => _reading = false);
    }
  }

  String? _warning(AppLocalizations labels) => switch (_status) {
    ReceiptStatus.failed => labels.receiptFailedStatus,
    ReceiptStatus.pending => labels.receiptPending,
    ReceiptStatus.incoming => labels.receiptIncoming,
    ReceiptStatus.unclear => labels.receiptUnknown,
    _ => null,
  };

  Future<bool> _commit(PaymentDraft draft) async {
    final labels = AppLocalizations.of(context);
    final repository = ref.read(paymentsRepositoryProvider);
    final reviewed = <String>{};
    if (_warning(labels) case final warning?) {
      final confirmed = await showConfirmDialog(
        context,
        title: labels.confirmPayment,
        message: '$warning\n${labels.paymentCounts}',
        confirmLabel: labels.saveAnyway,
      );
      if (!mounted || !confirmed) return false;
    }
    final removed = <String>{if (_removed && _original != null) _original!.id};
    final storage = _proof != null || removed.isNotEmpty ? await ref.read(attachmentRepositoryProvider.future) : null;
    while (mounted) {
      try {
        await repository.save(
          draft,
          paymentId: _payment?.id,
          attachments: storage,
          proof: _proof,
          removed: removed,
          reviewed: reviewed,
        );
        return true;
      } on DuplicatePayment catch (match) {
        if (!mounted) return false;
        final confirmed = await showConfirmDialog(
          context,
          title: labels.duplicatePayment,
          message:
              '${match.site} · ${match.date}\n${match.payee} · ${formatPaise(match.amountPaise)}\n${labels.paymentCounts}',
          confirmLabel: labels.saveAnyway,
        );
        if (!confirmed) return false;
        reviewed.add(match.id);
      }
    }
    return false;
  }

  @override
  void dispose() {
    _upi.dispose();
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
    if (date != null && mounted) {
      setState(() {
        _dateEdited = true;
        _date = date;
      });
    }
  }

  Future<void> _save() async {
    if (_saving || _reading || _loadingProof) return;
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
      upiTransactionId: _upi.text,
    );
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      if (!await _commit(draft)) {
        if (mounted) setState(() => _saving = false);
        return;
      }
    } catch (error) {
      debugPrint('Saving payment failed: ${error.runtimeType}');
      if (mounted) {
        setState(() {
          _saving = false;
          _notice = _proof == null ? l10n.saveFailed : l10n.proofSaveError;
        });
      }
      return;
    }
    refreshEntries(container.invalidate);
    if (!mounted) return;
    if (!_editing) {
      try {
        await ref.read(lastUsedProvider).setPaymentMode(draft.mode);
      } catch (error) {
        debugPrint('Remembering payment mode failed: ${error.runtimeType}');
      }
    }
    if (!mounted) return;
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
    final image = _proof == null ? (_removed ? null : _original?.file) : File(_proof!);
    return PopScope(
      canPop: !_saving,
      child: AbsorbPointer(
        absorbing: _saving,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!_editing) Text(l10n.addPayment, style: Theme.of(context).textTheme.titleLarge),
            if (_editing || image != null || _status != null)
              EntryPlaceFields(
                date: _date,
                siteId: _siteId,
                onPickDate: _pickDate,
                onSite: (id) => setState(() => _siteId = id),
              )
            else ...[
              LogDateTile(date: _date, onTap: _pickDate),
            ],
            const SizedBox(height: AppSpacing.md),
            if (_loadingProof)
              const LinearProgressIndicator()
            else if (_loadFailed)
              Text(l10n.loadErrorTitle)
            else
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.xs,
                children: [
                  if (image != null) ...[
                    PageThumbnail(
                      file: image,
                      pdf: false,
                      onTap: () => showDialog<void>(
                        context: context,
                        builder: (context) => Dialog(
                          child: InteractiveViewer(
                            child: Image.file(image, errorBuilder: (_, _, _) => Text(l10n.loadErrorTitle)),
                          ),
                        ),
                      ),
                    ),
                    IconButton(tooltip: l10n.removePhoto, onPressed: _removeProof, icon: const Icon(Icons.close)),
                  ],
                  OutlinedButton.icon(
                    onPressed: _pickProof,
                    icon: const Icon(Icons.photo_library_outlined),
                    label: Text(image == null ? l10n.scanPayment : l10n.replaceReceipt),
                  ),
                ],
              ),
            if (_reading) ...[
              const LinearProgressIndicator(),
              Text(l10n.readingReceipt),
            ] else ...[
              if (_notice != null) Text(_notice!),
              if (_warning(l10n) case final message?)
                Text(message, style: TextStyle(color: Theme.of(context).colorScheme.error)),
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
                autofocus: !_editing && widget.screenshot == null,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: l10n.payeeLabel,
                  hintText: l10n.payeeHint,
                  errorText: _payeeError,
                ),
              ),
              optionsViewBuilder: (context, onSelected, options) =>
                  _PayeeSuggestions(options: options, onSelected: onSelected),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              key: PaymentForm.amountKey,
              controller: _amount,
              onChanged: (_) => _amountEdited = true,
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
                    onSelected: (_) => setState(() {
                      _modeEdited = true;
                      _mode = mode;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (_mode == PaymentMode.upi || _status != null || _upi.text.isNotEmpty) ...[
              TextField(
                controller: _upi,
                onChanged: (_) => _upiEdited = true,
                decoration: InputDecoration(labelText: l10n.upiId),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            TextField(
              key: PaymentForm.notesKey,
              controller: _notes,
              minLines: 1,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l10n.paymentNotesLabel, hintText: l10n.paymentNotesHint),
            ),
            const SizedBox(height: AppSpacing.s2xl),
            FilledButton(
              key: PaymentForm.saveKey,
              onPressed: _saving || _reading || _loadingProof ? null : _save,
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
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
