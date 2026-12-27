import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/day_state.dart';
import '../data/entry_refresh.dart';
import '../data/labour_repository.dart';
import '../data/log_sections.dart';
import '../data/providers.dart';
import '../data/trades_state.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/entry_kind.dart';
import '../models/local_date.dart';
import '../models/trade.dart';
import '../theme/app_theme.dart';
import '../widgets/entry_view_sheet.dart';
import '../widgets/log_date_picker.dart';
import '../widgets/labour_chips.dart';
import 'move_labour_dialog.dart';

class LabourRows extends ConsumerWidget {
  const LabourRows({super.key, required this.siteId, required this.date, this.editing = false});

  final String siteId;
  final LocalDate date;
  final bool editing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final labels = AppLocalizations.of(context);
    final trades = ref.watch(tradesProvider);
    final counts = ref.watch(labourCountsProvider((siteId, date)));
    if (trades.hasError) {
      debugPrint('Loading labour trades failed: ${trades.error}\n${trades.stackTrace}');
    }
    if (counts.hasError) {
      debugPrint(
        'Loading labour for $siteId on $date failed: ${counts.error}\n${counts.stackTrace}',
      );
    }
    if (trades.hasError || counts.hasError) return Text(labels.loadErrorTitle);
    if (!trades.hasValue || !counts.hasValue) return const LinearProgressIndicator();

    if (editing) {
      final editable = [
        for (final trade in trades.requireValue)
          if (!trade.archived || counts.requireValue.containsKey(trade.id)) trade,
      ];
      if (editable.isEmpty) {
        return Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Text(labels.tradesEmpty),
        );
      }
      return LabourSheet(siteId: siteId, date: date, trades: editable, counts: counts.requireValue);
    }

    return LabourChips(
      counts: [
        for (final trade in trades.requireValue)
          if (counts.requireValue[trade.id] case final int count) (trade.name, count),
      ],
      onTap: () => showLabourDay(context, siteId, date),
    );
  }
}

/// The day's labour read-only: every trade with its count and a Move
/// action. Edit opens the Labour sheet.
Future<void> showLabourDay(BuildContext context, String siteId, LocalDate date) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final labels = AppLocalizations.of(context);
  // Await both: on the Overview, or with the Log's labour section closed,
  // nothing on screen has loaded them yet.
  final countsFuture = container.read(labourCountsProvider((siteId, date)).future);
  final trades = await container.read(tradesProvider.future);
  final counts = await countsFuture;
  if (!context.mounted) return;
  final view = await showEntryView(
    context,
    title: labels.kindLabour,
    lines: placeLines(context, container, siteId, date),
    canDelete: false,
    extra: Builder(
      builder: (sheet) => Column(
        children: [
          for (final trade in trades)
            if (counts[trade.id] case final int count)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(labels.labourCount(trade.name, count)),
                trailing: Tooltip(
                  message: labels.moveLabour(trade.name),
                  child: TextButton.icon(
                    icon: const Icon(Icons.drive_file_move_outline),
                    label: Text(labels.move),
                    onPressed: () {
                      Navigator.pop(sheet);
                      showDialog<void>(
                        context: context,
                        builder: (_) => MoveLabourDialog(siteId: siteId, date: date, trade: trade),
                      );
                    },
                  ),
                ),
              ),
        ],
      ),
    ),
  );
  if (view == EntryViewAction.edit && context.mounted) await LabourSheet.show(context, siteId, date);
}

class LabourSheet extends ConsumerStatefulWidget {
  const LabourSheet({
    super.key,
    required this.siteId,
    required this.date,
    required this.trades,
    required this.counts,
  });

  final String siteId;
  final LocalDate date;
  final List<Trade> trades;
  final Map<String, int> counts;

  static Future<void> show(BuildContext context, String siteId, LocalDate date) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
          child: _LabourEditor(siteId: siteId, date: date),
        ),
      ),
    );
  }

  @override
  ConsumerState<LabourSheet> createState() => _LabourSheetState();
}

/// The Labour sheet's date and that day's counts. Picking another date
/// loads that day's counts, and Save writes that day.
class _LabourEditor extends ConsumerStatefulWidget {
  const _LabourEditor({required this.siteId, required this.date});

  final String siteId;
  final LocalDate date;

  @override
  ConsumerState<_LabourEditor> createState() => _LabourEditorState();
}

class _LabourEditorState extends ConsumerState<_LabourEditor> {
  late LocalDate _date = widget.date;

  Future<void> _pickDate() async {
    final date = await pickLogDate(context, _date, ref.read(todayProvider));
    if (date != null && mounted) setState(() => _date = date);
  }

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(AppLocalizations.of(context).kindLabour, style: Theme.of(context).textTheme.titleLarge),
                LogDateTile(date: _date, onTap: _pickDate),
              ],
            ),
          ),
          Flexible(
            child: LabourRows(key: ValueKey(_date), siteId: widget.siteId, date: _date, editing: true),
          ),
        ],
      );
}

class _LabourSheetState extends ConsumerState<LabourSheet> {
  late final fields = {
    for (final trade in widget.trades)
      trade.id: TextEditingController(text: '${widget.counts[trade.id] ?? 0}'),
  };
  bool saving = false;
  String? error;

  @override
  void dispose() {
    for (final field in fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  int? _validateCount(Trade trade) {
    final text = fields[trade.id]!.text.trim();
    final count = int.tryParse(text, radix: 10);
    if (count == null || count < 0) {
      setState(() => error = AppLocalizations.of(context).invalidLabourCount(trade.name));
      return null;
    }
    return count;
  }

  void _step(Trade trade, int change) {
    final count = _validateCount(trade);
    if (count == null || count + change < 0) return;
    fields[trade.id]!.text = '${count + change}';
    setState(() => error = null);
  }

  Future<void> _save() async {
    final changes = <String, int>{};
    for (final trade in widget.trades) {
      final count = _validateCount(trade);
      if (count == null) return;
      if (count != (widget.counts[trade.id] ?? 0)) changes[trade.id] = count;
    }
    setState(() => saving = true);
    final UndoLabourDeletion? undo;
    try {
      undo = await ref.read(labourRepositoryProvider).save(widget.siteId, widget.date, changes);
    } catch (exception, stack) {
      debugPrint('Saving labour failed: $exception\n$stack');
      if (!mounted) return;
      setState(() {
        saving = false;
        error = AppLocalizations.of(context).saveFailed;
      });
      return;
    }
    if (!mounted) return;
    final container = ProviderScope.containerOf(context, listen: false);
    refreshLabour(container, widget.siteId, widget.date);
    if (undo != null) _offerUndo(container, undo);
    container.read(entrySavedProvider.notifier).saved(EntryKind.labour, widget.siteId, widget.date);
    Navigator.pop(context);
  }

  void _offerUndo(ProviderContainer container, UndoLabourDeletion undo) {
    final messenger = ScaffoldMessenger.of(context);
    final labels = AppLocalizations.of(context);
    final siteId = widget.siteId;
    final date = widget.date;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(labels.labourCleared),
          action: SnackBarAction(
            label: labels.undo,
            onPressed: () async {
              try {
                await undo();
              } catch (exception, stack) {
                debugPrint('Restoring labour for $siteId on $date failed: $exception\n$stack');
                if (messenger.mounted) {
                  messenger.showSnackBar(SnackBar(content: Text(labels.saveFailed)));
                }
                return;
              }
              if (messenger.mounted) refreshLabour(container, siteId, date);
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context);
    return PopScope(
      canPop: !saving,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    for (final trade in widget.trades)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                        child: Row(
                          children: [
                            Expanded(child: Text(trade.name)),
                            IconButton(
                              icon: const Icon(Icons.remove),
                              onPressed: saving ? null : () => _step(trade, -1),
                            ),
                            SizedBox(
                              width: 76,
                              child: TextField(
                                controller: fields[trade.id],
                                enabled: !saving,
                                keyboardType: TextInputType.number,
                                textAlign: TextAlign.center,
                                onTap: () {
                                  final field = fields[trade.id]!;
                                  field.selection = TextSelection(
                                    baseOffset: 0,
                                    extentOffset: field.text.length,
                                  );
                                },
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.add),
                              onPressed: saving ? null : () => _step(trade, 1),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (error != null)
              Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            FilledButton(onPressed: saving ? null : _save, child: Text(labels.save)),
          ],
        ),
      ),
    );
  }
}
