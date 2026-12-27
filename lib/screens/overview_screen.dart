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
import '../models/trade.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../utils/money.dart';
import '../utils/quantity.dart';
import '../widgets/bill_row.dart';
import '../widgets/day_section.dart' show kindTitle;
import '../widgets/empty_state.dart';
import '../widgets/log_date_picker.dart';
import '../widgets/material_rows.dart';
import '../widgets/material_type.dart';
import '../widgets/outline_tag.dart';
import '../widgets/payment_rows.dart';
import '../widgets/quotation_rows.dart';
import '../widgets/work_note_row.dart';
import 'bill_screen.dart';
import 'labour_sheet.dart';
import 'material_log_screen.dart';
import 'move_labour_dialog.dart';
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
  static ValueKey<String> dateHeaderKey(LocalDate date) => ValueKey('overview-date-$date');
  static ValueKey<String> moveLabourKey(String siteId, LocalDate date, String tradeId) =>
      ValueKey('overview-move-$siteId-$date-$tradeId');
  static ValueKey<String> siteHeaderKey(LocalDate date, String siteId) => ValueKey('overview-site-$date-$siteId');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final failed = ref.watch(overviewProvider.select((days) => days.hasError));
    final days = ref.watch(visibleOverviewProvider);
    final totals = ref.watch(overviewTotalsProvider);
    final oneSite = ref.watch(overviewFilterProvider.select((filter) => filter.siteId != null));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.overviewTitle)),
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

/// The totals card, then a date header per date and each site's entries,
/// built as they scroll into view.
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
      for (final day in days) ...[
        () => _DateHeader(date: day.date),
        for (final siteDay in day.sites) ...[
          if (!oneSite) () => _SiteHeader(siteDay: siteDay),
          () => _SiteDayEntries(siteDay: siteDay),
        ],
      ],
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.xs),
      child: Wrap(
        spacing: AppSpacing.xs,
        runSpacing: AppSpacing.xs,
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

class _FilterButton extends StatelessWidget {
  const _FilterButton({super.key, required this.icon, required this.label, required this.onPressed});

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
          const Icon(Icons.expand_more, size: 18),
        ],
      ),
    );
  }
}

/// The range's totals, one block per kind that has any. Starts open.
class _TotalsCard extends StatelessWidget {
  const _TotalsCard({required this.totals});

  final OverviewTotals totals;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final body = textTheme.bodyMedium?.copyWith(color: AppColors.body);
    Widget block(EntryKind kind, List<String> lines) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(kindTitle(l10n, kind), style: textTheme.labelMedium?.copyWith(color: AppColors.mute)),
          for (final line in lines) Text(line, style: body),
        ],
      ),
    );
    return Card(
      margin: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.xs, AppSpacing.lg, AppSpacing.xs),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        key: OverviewScreen.totalsKey,
        initiallyExpanded: true,
        title: Text(l10n.overviewTotals, style: textTheme.titleMedium),
        childrenPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (totals.materials.isNotEmpty)
            block(EntryKind.materials, [
              for (final total in totals.materials)
                l10n.materialTotalLine(
                  total.materialName,
                  materialTypeLabel(l10n, total.type),
                  formatQuantity(total.quantity),
                  total.unit,
                ),
            ]),
          if (totals.labour.isNotEmpty)
            block(EntryKind.labour, [
              for (final total in totals.labour) l10n.labourTotalLine(total.tradeName, total.workerDays),
            ]),
          if (totals.billCount > 0)
            block(EntryKind.bills, [
              l10n.billsTotalLine(totals.billCount, formatPaise(totals.billsPaise)),
              if (totals.billsWithoutAmount > 0) l10n.billsWithoutAmount(totals.billsWithoutAmount),
            ]),
          if (totals.payees.isNotEmpty)
            block(EntryKind.payments, [
              for (final payee in totals.payees) l10n.payeeTotalLine(payee.name, formatPaise(payee.amountPaise)),
              l10n.paymentsTotalLine(formatPaise(totals.paymentsPaise)),
            ]),
        ],
      ),
    );
  }
}

class _DateHeader extends StatelessWidget {
  const _DateHeader({required this.date});

  final LocalDate date;

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: OverviewScreen.dateHeaderKey(date),
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.xxs),
      child: Text(formatLogDate(context, date), style: Theme.of(context).textTheme.titleMedium),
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
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.xs, AppSpacing.lg, 0),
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
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final site = siteDay.site;
    final date = siteDay.date;
    final note = siteDay.workNote;
    final bodies = <EntryKind, Widget>{
      if (note != null)
        EntryKind.workDone: WorkNoteRow(note: note, onTap: () => openWorkDone(context, site, date, view: true)),
      if (siteDay.labour.isNotEmpty)
        EntryKind.labour: Column(
          children: [
            for (final line in siteDay.labour)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.labourCount(line.tradeName, line.count)),
                trailing: IconButton(
                  key: OverviewScreen.moveLabourKey(site.id, date, line.tradeId),
                  tooltip: l10n.moveLabour(line.tradeName),
                  icon: const Icon(Icons.drive_file_move_outline),
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (context) => MoveLabourDialog(
                      siteId: site.id,
                      date: date,
                      trade: Trade(id: line.tradeId, name: line.tradeName),
                    ),
                  ),
                ),
                onTap: () => showLabourDay(context, site.id, date),
              ),
          ],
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
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Text(kindTitle(l10n, kind), style: textTheme.labelMedium?.copyWith(color: AppColors.mute)),
              ),
              body,
            ],
        ],
      ),
    );
  }
}
