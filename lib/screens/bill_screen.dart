import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/bills_repository.dart';
import '../data/contractors_state.dart';
import '../data/day_state.dart';
import '../data/entry_refresh.dart';
import '../data/log_sections.dart';
import '../data/providers.dart';
import '../data/sites_state.dart';
import '../data/trades_state.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/attachment.dart';
import '../models/contractor.dart';
import '../models/entry_enums.dart';
import '../models/entry_kind.dart';
import '../models/local_date.dart';
import '../models/pick_list_item.dart';
import '../models/site.dart';
import '../models/trade.dart';
import '../theme/app_theme.dart';
import '../utils/money.dart';
import '../widgets/log_date_picker.dart';
import '../widgets/photo_strip.dart';
import '../widgets/entry_view_sheet.dart';
import '../widgets/undo_delete.dart';

Future<void> openBill(BuildContext context, Site site, LocalDate date, {Bill? bill, List<String>? shared}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final messenger = ScaffoldMessenger.of(context);
  final labels = AppLocalizations.of(context);
  var source = bill?.source ?? BillSource.share;
  var pages = shared ?? const <String>[];
  if (bill == null && shared == null) {
    final picked = await pickPages(context, container.read(photoPickersProvider));
    if (picked == null || !context.mounted) return;
    source = picked.source;
    pages = picked.paths;
  }
  if (bill != null) {
    final view = await showEntryView(
      context,
      title: bill.contractor ?? bill.number ?? labels.addBill,
      lines: [
        ...placeLines(context, container, bill.siteId, bill.logDate),
        (labels.viewContractor, bill.contractor),
        (labels.viewTrade, bill.trade),
        (labels.viewAmount, switch (bill.amountPaise) { final amount? => formatPaise(amount), null => null }),
        (labels.billNumber, bill.number),
        (labels.billDate, switch (bill.billDate) { final date? => formatLogDate(context, date), null => null }),
        (labels.viewNotes, bill.notes),
      ],
      owner: AttachmentOwner.contractorBill,
      ownerId: bill.id,
    );
    if (view == null || !context.mounted) return;
    if (view == EntryViewAction.delete) return _deleteBill(container, messenger, labels, bill, site, date);
  }
  final delete = await Navigator.push<bool>(
    context,
    MaterialPageRoute(
      builder: (_) => BillScreen(site: site, date: date, source: source, pages: pages, bill: bill),
    ),
  );
  if (delete != true || bill == null) return;
  await _deleteBill(container, messenger, labels, bill, site, date);
}

Future<void> _deleteBill(
  ProviderContainer container,
  ScaffoldMessengerState messenger,
  AppLocalizations labels,
  Bill bill,
  Site site,
  LocalDate date,
) async {
  await deleteWithUndo(
    container: container,
    messenger: messenger,
    l10n: labels,
    id: bill.id,
    delete: () async {
      final attachments = await container.read(attachmentRepositoryProvider.future);
      await attachments.deleteOwner(AttachmentOwner.contractorBill, bill.id);
    },
    reload: () async {
      await container.read(dayBillsProvider((site.id, date)).future);
    },
  );
}

class BillScreen extends ConsumerStatefulWidget {
  const BillScreen({
    super.key,
    required this.site,
    required this.date,
    required this.source,
    required this.pages,
    this.bill,
  });

  final Site site;
  final LocalDate date;
  final BillSource source;
  final List<String> pages;
  final Bill? bill;

  @override
  ConsumerState<BillScreen> createState() => _BillScreenState();
}

class _BillScreenState extends ConsumerState<BillScreen> {
  late String _siteId = widget.site.id;
  late LocalDate _date = widget.date;
  late LocalDate? _billDate = widget.bill?.billDate;
  late String? _contractorId = widget.bill?.contractorId;
  late String? _tradeId = widget.bill?.tradeId;
  late final _number = TextEditingController(text: widget.bill?.number);
  late final _notes = TextEditingController(text: widget.bill?.notes);
  late final _amount = TextEditingController(
    text: widget.bill?.amountPaise == null ? '' : editablePaise(widget.bill!.amountPaise!),
  );
  late final _picked = [...widget.pages];
  final _removed = <String>{};
  late final Future<List<Attachment>> _saved = widget.bill == null
      ? Future.value(const [])
      : ref
            .read(attachmentRepositoryProvider.future)
            .then((repository) => repository.list(AttachmentOwner.contractorBill, widget.bill!.id));
  bool _saving = false;

  @override
  void dispose() {
    _number.dispose();
    _amount.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickBillDate() async {
    final initial = (_billDate ?? _date).toDateTime();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(initial.year - 100),
      lastDate: DateTime(initial.year + 100),
    );
    if (picked != null && mounted) setState(() => _billDate = LocalDate.fromDateTime(picked));
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final repository = ref.read(billsRepositoryProvider);
    try {
      final attachments = await ref.read(attachmentRepositoryProvider.future);
      if (!mounted) return;
      await repository.save(
        attachments,
        siteId: _siteId,
        logDate: _date,
        source: widget.source,
        pages: _picked,
        editingId: widget.bill?.id,
        removed: _removed,
        contractorId: _contractorId,
        tradeId: _tradeId,
        number: _number.text,
        billDate: _billDate,
        amountPaise: parsePaise(_amount.text),
        notes: _notes.text,
      );
    } catch (error, stack) {
      debugPrint('Saving bill failed: $error\n$stack');
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).saveFailed)));
      return;
    }
    if (!mounted) return;
    refreshEntries(ref.invalidate);
    ref.read(entrySavedProvider.notifier).saved(EntryKind.bills, _siteId, _date);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context);
    final sites = pickable(ref.watch(sitesProvider).value ?? <Site>[widget.site], keepId: _siteId);
    final contractorList = ref.watch(contractorsProvider);
    final tradeList = ref.watch(tradesProvider);
    final contractors = pickable(contractorList.value ?? const <Contractor>[], keepId: _contractorId);
    final trades = pickable(tradeList.value ?? const <Trade>[], keepId: _tradeId);
    final hasPages = _picked.isNotEmpty || (widget.bill?.pageCount ?? 0) > _removed.length;
    final invalidAmount = _amount.text.trim().isNotEmpty && (parsePaise(_amount.text) ?? 0) <= 0;
    const gap = SizedBox(height: AppSpacing.md);
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(
          title: Text(labels.addBill),
          actions: [
            if (widget.bill != null)
              IconButton(
                tooltip: labels.delete,
                onPressed: _saving ? null : () => Navigator.pop(context, true),
                icon: const Icon(Icons.delete_outline),
              ),
          ],
        ),
        body: SafeArea(
          child: AbsorbPointer(
            absorbing: _saving,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: _siteId,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: labels.siteLabel),
                    items: [for (final site in sites) DropdownMenuItem(value: site.id, child: Text(site.name))],
                    onChanged: (id) {
                      if (id != null) setState(() => _siteId = id);
                    },
                  ),
                  LogDateTile(
                    date: _date,
                    onTap: () async {
                      final date = await pickLogDate(context, _date, ref.read(todayProvider));
                      if (date != null && mounted) setState(() => _date = date);
                    },
                  ),
                  PhotoStrip(
                    saved: _saved,
                    removed: _removed,
                    picked: _picked,
                    onAdd: (paths) => setState(() => _picked.addAll(paths)),
                    onRemove: (index) => setState(() => _picked.removeAt(index)),
                    onRemoveSaved: (id) => setState(() => _removed.add(id)),
                  ),
                  gap,
                  if (contractorList.hasError || tradeList.hasError) Text(labels.loadErrorTitle),
                  if (contractorList.hasValue && tradeList.hasValue) ...[
                    DropdownButtonFormField<String>(
                      initialValue: _contractorId ?? '',
                      isExpanded: true,
                      decoration: InputDecoration(labelText: labels.billContractor),
                      items: [
                        DropdownMenuItem(value: '', child: Text(labels.supplierNone)),
                        for (final contractor in contractors)
                          DropdownMenuItem(value: contractor.id, child: Text(contractor.name)),
                      ],
                      onChanged: (id) => setState(() {
                        final contractor = contractors.where((item) => item.id == id).firstOrNull;
                        _contractorId = contractor?.id;
                        final tradeId = contractor?.tradeId;
                        _tradeId = trades.any((trade) => trade.id == tradeId && !trade.archived) ? tradeId : null;
                      }),
                    ),
                    gap,
                    DropdownButtonFormField<String>(
                      key: ValueKey(_tradeId),
                      initialValue: _tradeId ?? '',
                      isExpanded: true,
                      decoration: InputDecoration(labelText: labels.tradeLabel),
                      items: [
                        DropdownMenuItem(value: '', child: Text(labels.noTrade)),
                        for (final trade in trades) DropdownMenuItem(value: trade.id, child: Text(trade.name)),
                      ],
                      onChanged: (id) => setState(() => _tradeId = id == '' ? null : id),
                    ),
                    gap,
                  ],
                  TextField(
                    controller: _number,
                    decoration: InputDecoration(labelText: labels.billNumber),
                  ),
                  gap,
                  TextField(
                    controller: _amount,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: labels.billAmount,
                      errorText: invalidAmount ? labels.billAmountError : null,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(labels.billDate),
                    onTap: _pickBillDate,
                    subtitle: _billDate == null ? null : Text(formatLogDate(context, _billDate!)),
                    trailing: _billDate == null
                        ? const Icon(Icons.calendar_today_outlined)
                        : IconButton(
                            tooltip: labels.clearBillDate,
                            onPressed: () => setState(() => _billDate = null),
                            icon: const Icon(Icons.close),
                          ),
                  ),
                  TextField(
                    controller: _notes,
                    maxLines: 3,
                    minLines: 1,
                    decoration: InputDecoration(labelText: labels.billNotes),
                  ),
                  gap,
                  FilledButton(
                    onPressed: hasPages && !invalidAmount && !_saving ? _save : null,
                    child: Text(labels.save),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
