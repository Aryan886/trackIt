import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/entry_refresh.dart';
import '../data/providers.dart';
import '../data/sites_state.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/local_date.dart';
import '../models/trade.dart';
import '../widgets/log_date_picker.dart';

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

  Future<void> _pickDate() async {
    final selected = await pickLogDate(context, date, ref.read(todayProvider));
    if (selected != null && mounted) setState(() => date = selected);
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
    final container = ProviderScope.containerOf(context, listen: false);
    refreshLabour(container, widget.siteId, widget.date);
    refreshLabour(container, siteId, date);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context);
    final sites = ref.watch(sitesProvider);
    if (sites.hasError) {
      debugPrint('Loading sites for labour move failed: ${sites.error}\n${sites.stackTrace}');
    }
    final unchanged = siteId == widget.siteId && date == widget.date;
    return PopScope(
      canPop: !saving,
      child: AlertDialog(
        scrollable: true,
        title: Text(labels.moveLabour(widget.trade.name)),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (sites.hasError)
              Text(labels.loadErrorTitle)
            else if (!sites.hasValue)
              const LinearProgressIndicator()
            else
              DropdownButton<String>(
                value: siteId,
                isExpanded: true,
                items: [
                  for (final site in sites.requireValue)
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
              label: Text(formatLogDate(context, date)),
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
          FilledButton(
            onPressed: saving || unchanged || sites.hasError || !sites.hasValue ? null : _move,
            child: Text(labels.move),
          ),
        ],
      ),
    );
  }
}
