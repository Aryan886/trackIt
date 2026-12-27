import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/day_state.dart';
import '../data/providers.dart';
import '../data/sites_state.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/local_date.dart';
import '../models/trade.dart';
import '../utils/dates.dart';
import '../widgets/confirm_dialog.dart';

class MoveLabourDialog extends ConsumerStatefulWidget {
  const MoveLabourDialog({
    super.key,
    required this.siteId,
    required this.date,
    required this.trade,
  });

  final String siteId;
  final LocalDate date;
  final Trade trade;

  @override
  ConsumerState<MoveLabourDialog> createState() => _MoveLabourDialogState();
}

class _MoveLabourDialogState extends ConsumerState<MoveLabourDialog> {
  late String siteId = widget.siteId;
  late LocalDate date = widget.date;
  bool saving = false;
  bool failed = false;

  String _format(LocalDate date) =>
      formatDayDate(date, Localizations.localeOf(context).toLanguageTag());

  Future<void> _pickDate() async {
    final today = ref.read(todayProvider);
    final picked = await showDatePicker(
      context: context,
      initialDate: date.toDateTime(),
      firstDate: DateTime(2000),
      lastDate: today.addDays(365).toDateTime(),
    );
    if (!mounted || picked == null) return;
    final selected = LocalDate.fromDateTime(picked);
    if (selected == date) return;
    if (selected.isAfter(today)) {
      final labels = AppLocalizations.of(context);
      final confirmed = await showConfirmDialog(
        context,
        title: labels.futureDateTitle,
        message: labels.futureDateMessage(_format(selected)),
        confirmLabel: labels.futureDateConfirm,
      );
      if (!confirmed || !mounted) return;
    }
    setState(() => date = selected);
  }

  Future<void> _move() async {
    setState(() => saving = true);
    try {
      await ref
          .read(labourRepositoryProvider)
          .move(widget.siteId, widget.date, widget.trade.id, toSiteId: siteId, toDate: date);
    } catch (exception, stack) {
      debugPrint('Moving labour failed: $exception\n$stack');
      if (!mounted) return;
      setState(() {
        saving = false;
        failed = true;
      });
      return;
    }
    if (!mounted) return;
    refreshLabour(ref, widget.siteId, widget.date);
    refreshLabour(ref, siteId, date);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context);
    final sites = ref.watch(sitesProvider).value ?? const [];
    final unchanged = siteId == widget.siteId && date == widget.date;
    return PopScope(
      canPop: !saving,
      child: AlertDialog(
        scrollable: true,
        title: Text(labels.moveLabour(widget.trade.name)),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButton<String>(
              value: siteId,
              isExpanded: true,
              items: [
                for (final site in sites)
                  if (!site.archived)
                    DropdownMenuItem(
                      value: site.id,
                      child: Text(site.name, overflow: TextOverflow.ellipsis),
                    ),
              ],
              onChanged: saving
                  ? null
                  : (value) {
                      if (value != null) setState(() => siteId = value);
                    },
            ),
            TextButton.icon(
              onPressed: saving ? null : _pickDate,
              icon: const Icon(Icons.calendar_today),
              label: Text(_format(date)),
            ),
            Text(labels.mergeLabourHint),
            if (failed) Text(labels.saveFailed),
          ],
        ),
        actions: [
          TextButton(
            onPressed: saving ? null : () => Navigator.pop(context),
            child: Text(labels.cancel),
          ),
          FilledButton(onPressed: saving || unchanged ? null : _move, child: Text(labels.move)),
        ],
      ),
    );
  }
}
