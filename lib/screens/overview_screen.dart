import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/overview_repository.dart';
import '../data/overview_state.dart';
import '../data/overview_totals.dart';
import '../data/providers.dart';
import '../data/sites_state.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/date_range.dart';
import '../models/entry_kind.dart';
import '../models/local_date.dart';
import '../models/site.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../utils/money.dart';
import '../utils/quantity.dart';
import '../widgets/bill_row.dart';
import '../widgets/day_section.dart' show KindLabel, kindTitle;
import '../widgets/empty_state.dart';
import '../widgets/labour_chips.dart';
import '../widgets/log_date_picker.dart';
import '../widgets/material_rows.dart';
import '../widgets/material_type.dart';
import '../widgets/outline_tag.dart';
import '../widgets/payment_rows.dart';
import '../widgets/quotation_rows.dart';
import '../widgets/work_note_row.dart';
import 'bill_screen.dart';
import 'export_screen.dart';
import 'labour_sheet.dart';
import 'material_log_screen.dart';
import 'payment_screen.dart';
import 'quotation_screen.dart';
import 'work_done_screen.dart';

/// Every entry over a date range, filtered by site and kind, grouped by
/// date (newest first) and site, with the range's totals on top
/// (SPEC Screens 9). Tapping an entry opens the day page's edit screen.
class OverviewScreen extends ConsumerWidget {
  const OverviewScreen({super.key});

  static const rangeFilterKey = ValueKey('overview-range');
  static const siteFilterKey = ValueKey('overview-site');
  static const kindFilterKey = ValueKey('overview-kind');
  static const totalsKey = ValueKey('overview-totals');
  static const totalsSummaryKey = ValueKey('overview-totals-summary');
  static ValueKey<String> dateHeaderKey(LocalDate date) => ValueKey('overview-date-$date');
  static ValueKey<String> siteHeaderKey(LocalDate date, String siteId) => ValueKey('overview-site-$date-$siteId');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(overviewProvider);
    final failed = state.hasError;
    final days = ref.watch(visibleOverviewProvider);
    final totals = ref.watch(overviewTotalsProvider);
    final filter = ref.watch(overviewFilterProvider);
    final oneSite = filter.siteId != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.overviewTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.ios_share),
            tooltip: l10n.exportTitle,
            onPressed: failed || state.isLoading || days == null || days.isEmpty
                ? null
                : () => Navigator.push<void>(context, MaterialPageRoute(
                    builder: (_) => ExportScreen(filter: filter, days: days),
                  )),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _FilterBar(),
          Expanded(
            child: switch (days) {
              null when failed => const LoadErrorState(),
              null => const Center(child: CircularProgressIndicator()),
              [] => Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.s2xl),
                  child: Text(
                    l10n.overviewEmpty,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
              ),
              final days => _EntriesList(days: days, totals: totals, oneSite: oneSite),
            },
          ),
        ],
      ),
    );
  }
}

/// The totals card, then one card per date, built as they scroll into view.
class _EntriesList extends StatelessWidget {
  const _EntriesList({required this.days, required this.totals, required this.oneSite});

  final List<OverviewDay> days;
  final OverviewTotals? totals;
  final bool oneSite;

  @override
  Widget build(BuildContext context) {
    final totals = this.totals;
    final items = <Widget Function()>[
      if (totals != null && !totals.isEmpty) () => _TotalsCard(totals: totals),
      for (final day in days) () => _DayCard(day: day, oneSite: oneSite),
    ];
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: AppSpacing.s2xl),
      itemCount: items.length,
      itemBuilder: (context, index) => items[index](),
    );
  }
}

/// Range, site and kind buttons, each opening a sheet of choices.
class _FilterBar extends ConsumerWidget {
  const _FilterBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final choice = ref.watch(overviewChoiceProvider);
    final sites = ref.watch(sitesProvider).value ?? const <Site>[];
    final notifier = ref.read(overviewChoiceProvider.notifier);
    final custom = choice.custom;
    final siteName = sites.where((site) => site.id == choice.siteId).firstOrNull?.name;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.xs),
      child: Row(
        spacing: AppSpacing.xs,
        children: [
          _FilterButton(
            key: OverviewScreen.rangeFilterKey,
            icon: Icons.date_range_outlined,
            label: custom == null ? _presetLabel(l10n, choice.preset) : _customLabel(context, custom),
            onPressed: () => _pickRange(context, ref, choice),
          ),
          _FilterButton(
            key: OverviewScreen.siteFilterKey,
            icon: Icons.location_on_outlined,
            label: siteName ?? l10n.allSites,
            onPressed: () async {
              final picked = await _pickOne<String>(context, l10n.siteFilterLabel, [
                (null, l10n.allSites, null),
                for (final site in [...sites.where((s) => !s.archived), ...sites.where((s) => s.archived)])
                  (site.id, site.name, site.archived ? l10n.archivedTag : null),
              ], choice.siteId);
              if (picked != null) notifier.site(picked.value);
            },
          ),
          _FilterButton(
            key: OverviewScreen.kindFilterKey,
            icon: Icons.filter_list,
            label: choice.kind == null ? l10n.allKinds : kindTitle(l10n, choice.kind!),
            onPressed: () async {
              final picked = await _pickOne<EntryKind>(context, l10n.kindFilterLabel, [
                (null, l10n.allKinds, null),
                for (final kind in EntryKind.values) (kind, kindTitle(l10n, kind), null),
              ], choice.kind);
              if (picked != null) notifier.kind(picked.value);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _pickRange(BuildContext context, WidgetRef ref, OverviewChoice choice) async {
    final l10n = AppLocalizations.of(context);
    final notifier = ref.read(overviewChoiceProvider.notifier);
    final picked = await _pickOne<RangePreset>(context, l10n.rangeFilterLabel, [
      for (final preset in RangePreset.values) (preset, _presetLabel(l10n, preset), null),
    ], choice.preset);
    final preset = picked?.value;
    if (preset == null || !context.mounted) return;
    if (preset != RangePreset.custom) {
      notifier.preset(preset);
      return;
    }
    final today = ref.read(todayProvider);
    final current = ref.read(overviewFilterProvider).range;
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: today.addDays(365).toDateTime(),
      initialDateRange: DateTimeRange(start: current.start.toDateTime(), end: current.end.toDateTime()),
    );
    if (range == null) return;
    notifier.custom(DateRange(LocalDate.fromDateTime(range.start), LocalDate.fromDateTime(range.end)));
  }
}

String _presetLabel(AppLocalizations l10n, RangePreset preset) => switch (preset) {
  RangePreset.today => l10n.rangeToday,
  RangePreset.thisWeek => l10n.rangeThisWeek,
  RangePreset.thisMonth => l10n.rangeThisMonth,
  RangePreset.custom => l10n.rangeCustom,
};

String _customLabel(BuildContext context, DateRange range) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  return AppLocalizations.of(context).rangeCustomLabel(
    formatShortDate(range.start, locale),
    formatShortDate(range.end, locale),
  );
}

/// The option the engineer tapped, wrapped so "all" (null) differs from
/// dismissing the sheet (a null result).
typedef _Picked<T> = ({T? value});

/// A sheet of [options] (value, label, optional tag), with [current] ticked.
Future<_Picked<T>?> _pickOne<T>(
  BuildContext context,
  String title,
  List<(T?, String, String?)> options,
  T? current,
) {
  return showModalBottomSheet<_Picked<T>>(
    context: context,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          ListTile(title: Text(title, style: Theme.of(context).textTheme.titleMedium)),
          for (final (value, label, tag) in options)
            ListTile(
              title: Text(label),
              leading: Icon(value == current ? Icons.check : null),
              trailing: tag == null ? null : OutlineTag(label: tag, icon: Icons.inventory_outlined),
              onTap: () => Navigator.pop(context, (value: value)),
            ),
        ],
      ),
    ),
  );
}

/// A compact filter button; a long label (a site name) is cut with "…".
class _FilterButton extends StatelessWidget {
  const _FilterButton({super.key, required this.icon, required this.label, required this.onPressed});

  static const maxLabelWidth = 120.0;

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      ),
      icon: Icon(icon, size: 16),
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: maxLabelWidth),
            child: Text(label, overflow: TextOverflow.ellipsis, maxLines: 1),
          ),
          const Icon(Icons.expand_more, size: 16),
        ],
      ),
    );
  }
}

/// The range's totals. Starts collapsed on one summary line, one figure per
/// kind; opened, one block per kind with names left and bold figures right.
class _TotalsCard extends StatefulWidget {
  const _TotalsCard({required this.totals});

  final OverviewTotals totals;

  @override
  State<_TotalsCard> createState() => _TotalsCardState();
}

class _TotalsCardState extends State<_TotalsCard> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final totals = widget.totals;
    final name = textTheme.bodyMedium?.copyWith(color: AppColors.body);
    final figure = textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600);
    Widget line(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label, style: name)),
          const SizedBox(width: AppSpacing.md),
          Text(value, style: figure, textAlign: TextAlign.end),
        ],
      ),
    );
    Widget block(EntryKind kind, List<Widget> lines) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KindLabel(kind: kind),
          ...lines,
        ],
      ),
    );
    return Card(
      margin: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.xs, AppSpacing.lg, AppSpacing.xs),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        key: OverviewScreen.totalsKey,
        onExpansionChanged: (open) => setState(() => _open = open),
        title: Text(l10n.overviewTotals, style: textTheme.titleMedium),
        subtitle: _open
            ? null
            : Text(
                _summaryLine(l10n, totals),
                key: OverviewScreen.totalsSummaryKey,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: figure,
              ),
        childrenPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (totals.materials.isNotEmpty)
            block(EntryKind.materials, [
              for (final total in totals.materials)
                line(
                  l10n.materialTotalName(total.materialName, materialTypeLabel(l10n, total.type)),
                  l10n.quantityWithUnit(formatQuantity(total.quantity), total.unit),
                ),
            ]),
          if (totals.labour.isNotEmpty)
            block(EntryKind.labour, [
              for (final total in totals.labour) line(total.tradeName, l10n.workerDays(total.workerDays)),
            ]),
          if (totals.billCount > 0)
            block(EntryKind.bills, [
              line(l10n.billCount(totals.billCount), formatPaise(totals.billsPaise)),
              if (totals.billsWithoutAmount > 0)
                Text(l10n.billsWithoutAmount(totals.billsWithoutAmount), style: textTheme.bodySmall),
            ]),
          if (totals.payees.isNotEmpty)
            block(EntryKind.payments, [
              for (final payee in totals.payees) line(payee.name, formatPaise(payee.amountPaise)),
              line(l10n.totalPaid, formatPaise(totals.paymentsPaise)),
            ]),
        ],
      ),
    );
  }
}

/// "6 materials · 10 worker-days · ₹1,20,000.00 billed · ₹80,000.00 paid",
/// leaving out kinds with nothing in the range.
String _summaryLine(AppLocalizations l10n, OverviewTotals totals) {
  final summary = totals.summary;
  return [
    if (totals.materials.isNotEmpty) l10n.summaryMaterials(summary.materialCount),
    if (totals.labour.isNotEmpty) l10n.summaryWorkerDays(summary.workerDays),
    if (totals.billCount > 0) l10n.summaryBilled(formatPaise(summary.billedPaise)),
    if (totals.payees.isNotEmpty) l10n.summaryPaid(formatPaise(summary.paidPaise)),
  ].join(' · ');
}

/// One date: the date in a soft header strip, then each site's entries,
/// a hairline between sites.
class _DayCard extends StatelessWidget {
  const _DayCard({required this.day, required this.oneSite});

  final OverviewDay day;
  final bool oneSite;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, 0),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: const BorderSide(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ColoredBox(
            color: AppColors.canvasSoft,
            child: Padding(
              key: OverviewScreen.dateHeaderKey(day.date),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
              child: Text(formatLogDate(context, day.date), style: Theme.of(context).textTheme.titleMedium),
            ),
          ),
          for (final (i, siteDay) in day.sites.indexed) ...[
            if (i > 0) const Divider(height: 1, color: AppColors.hairline),
            if (!oneSite) _SiteHeader(siteDay: siteDay),
            _SiteDayEntries(siteDay: siteDay),
          ],
          const SizedBox(height: AppSpacing.md),
        ],
      ),
    );
  }
}

class _SiteHeader extends StatelessWidget {
  const _SiteHeader({required this.siteDay});

  final OverviewSiteDay siteDay;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      key: OverviewScreen.siteHeaderKey(siteDay.date, siteDay.site.id),
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, 0),
      child: Row(
        children: [
          const Icon(Icons.location_on_outlined, size: 18, color: AppColors.body),
          const SizedBox(width: AppSpacing.xxs),
          Flexible(
            child: Text(
              siteDay.site.name,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(color: AppColors.body),
            ),
          ),
          if (siteDay.site.archived) ...[
            const SizedBox(width: AppSpacing.xs),
            OutlineTag(label: l10n.archivedTag, icon: Icons.inventory_outlined),
          ],
        ],
      ),
    );
  }
}

/// One site's entries on one date, kinds in day-page order, with the day
/// page's rows. Empty kinds are left out.
class _SiteDayEntries extends StatelessWidget {
  const _SiteDayEntries({required this.siteDay});

  final OverviewSiteDay siteDay;

  @override
  Widget build(BuildContext context) {
    final site = siteDay.site;
    final date = siteDay.date;
    final note = siteDay.workNote;
    final bodies = <EntryKind, Widget>{
      if (note != null)
        EntryKind.workDone: WorkNoteRow(note: note, onTap: () => openWorkDone(context, site, date, view: true)),
      if (siteDay.labour.isNotEmpty)
        EntryKind.labour: LabourChips(
          counts: [for (final line in siteDay.labour) (line.tradeName, line.count)],
          onTap: () => showLabourDay(context, site.id, date),
        ),
      if (siteDay.materials.isNotEmpty)
        EntryKind.materials: MaterialRows(
          entries: siteDay.materials,
          onOpen: (entry) => openMaterialLog(context, entry),
        ),
      if (siteDay.quotations.isNotEmpty)
        EntryKind.quotations: QuotationRows(
          entries: siteDay.quotations,
          onOpen: (entry) => openQuotation(context, entry),
        ),
      if (siteDay.bills.isNotEmpty)
        EntryKind.bills: Column(
          children: [
            for (final bill in siteDay.bills)
              BillRow(bill: bill, onTap: () => openBill(context, site, date, bill: bill)),
          ],
        ),
      if (siteDay.payments.isNotEmpty)
        EntryKind.payments: PaymentRows(
          entries: siteDay.payments,
          onOpen: (entry) => openPayment(context, entry),
        ),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final kind in EntryKind.values)
            if (bodies[kind] case final body?) ...[
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.md),
                child: KindLabel(kind: kind),
              ),
              body,
            ],
        ],
      ),
    );
  }
}
