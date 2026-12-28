import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/overview_repository.dart';
import '../data/providers.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/entry_kind.dart';
import '../services/export_service.dart';
import '../services/report.dart';
import '../theme/app_theme.dart';
import '../utils/file_size.dart';
import '../widgets/day_section.dart' show kindTitle;
import 'export_result_screen.dart';

class ExportScreen extends ConsumerStatefulWidget {
  const ExportScreen({super.key, required this.filter, required this.days});

  final OverviewFilter filter;
  final List<OverviewDay> days;

  @override
  ConsumerState<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends ConsumerState<ExportScreen> {
  bool pdf = true;
  bool bills = false;
  bool work = false;
  bool busy = false;

  Future<bool> _confirm(int needed, int free) async {
    if (!mounted) return false;
    final labels = AppLocalizations.of(context);
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(labels.exportLow),
            content: Text(labels.exportSpace(formatFileSize(needed), formatFileSize(free))),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: Text(labels.cancel)),
              FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(labels.exportContinue)),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _generate() async {
    if (busy) return;
    final labels = AppLocalizations.of(context);
    final report = Report(widget.filter, widget.days, labels, ref.read(todayProvider));
    setState(() => busy = true);
    try {
      final repository = await ref.read(attachmentRepositoryProvider.future);
      if (!mounted) return;
      final plan = await ExportPlan.prepare(report, repository, pdf: pdf, bills: bills, work: work);
      if (!mounted) return;
      final result = await ref.read(exportServiceProvider).generate(plan, _confirm);
      if (result == null) return;
      try {
        if (mounted) {
          await Navigator.push<void>(context, MaterialPageRoute(builder: (_) => ExportResultScreen(result: result)));
        }
      } finally {
        await result.dispose();
      }
    } catch (error, stack) {
      debugPrint('Export failed: $error\n$stack');
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(labels.exportFailed)));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context);
    final filter = widget.filter;
    final site = filter.siteId == null ? labels.allSites : widget.days.first.sites.first.site.name;
    final kind = filter.kind == null ? labels.allKinds : kindTitle(labels, filter.kind!);
    return Scaffold(
      appBar: AppBar(title: Text(labels.exportTitle)),
      body: AbsorbPointer(
        absorbing: busy,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Text('$site · $kind', style: Theme.of(context).textTheme.titleMedium),
            Text('${filter.range.start} – ${filter.range.end}'),
            const SizedBox(height: AppSpacing.s2xl),
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(value: true, label: Text(labels.exportPdf)),
                ButtonSegment(value: false, label: Text(labels.exportExcel)),
              ],
              selected: {pdf},
              onSelectionChanged: (selection) => setState(() => pdf = selection.single),
            ),
            const SizedBox(height: AppSpacing.lg),
            SwitchListTile(
              title: Text(labels.exportBills),
              value: pdf && bills,
              onChanged: pdf && filter.shows(EntryKind.bills) ? (value) => setState(() => bills = value) : null,
            ),
            SwitchListTile(
              title: Text(labels.exportWork),
              value: pdf && work,
              onChanged: pdf && filter.shows(EntryKind.workDone) ? (value) => setState(() => work = value) : null,
            ),
            if (!pdf) Text(labels.exportNoImages),
            const SizedBox(height: AppSpacing.s2xl),
            FilledButton(onPressed: busy ? null : _generate, child: Text(labels.exportGenerate)),
            if (busy && ModalRoute.isCurrentOf(context) == true) const LinearProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
