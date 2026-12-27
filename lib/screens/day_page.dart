import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../data/day_state.dart';
import '../data/providers.dart';
import '../data/sites_state.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/entry_kind.dart';
import '../models/local_date.dart';
import '../models/site.dart';
import '../theme/app_theme.dart';
import '../widgets/day_section.dart';
import 'add_grid.dart';

/// One date + site: the pinned selectors and a section per entry kind.
class DayPage extends ConsumerWidget {
  const DayPage({super.key, required this.site});

  static const dateSelectorKey = ValueKey('date-selector');
  static const previousDayKey = ValueKey('previous-day');
  static const nextDayKey = ValueKey('next-day');
  static const siteSelectorKey = ValueKey('site-selector');

  final Site site;

  static const addButtonKey = ValueKey('add-entry');

  Future<void> _openAddGrid(BuildContext context, Map<EntryKind, int> counts) async {
    final kind = await AddGrid.show(context, counts);
    if (kind == null || !context.mounted) return;
    // Each kind's form arrives with its own slice.
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).comingSoon)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final date = ref.watch(selectedDateProvider);
    final counts = ref.watch(dayCountsProvider((site.id, date))).value ?? const {};
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        key: addButtonKey,
        tooltip: AppLocalizations.of(context).addEntry,
        onPressed: () => _openAddGrid(context, counts),
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _DateSelector(),
                  const SizedBox(height: AppSpacing.xs),
                  _SiteSelector(site: site),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Expanded(
              child: ListView(
                // Room under the last section so the + button never covers it.
                padding: const EdgeInsets.only(bottom: 88),
                children: [
                  for (final kind in EntryKind.values)
                    DaySection(kind: kind, count: counts[kind] ?? 0),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ‹ date ›: tap the date for a calendar, the arrows to step a day.
/// Moving onto a future date asks once to confirm.
class _DateSelector extends ConsumerWidget {
  const _DateSelector();

  Future<void> _goTo(BuildContext context, WidgetRef ref, LocalDate date) async {
    final today = ref.read(todayProvider);
    if (date.isAfter(today) && !await _confirmFuture(context, date)) return;
    ref.read(selectedDateProvider.notifier).select(date);
  }

  Future<bool> _confirmFuture(BuildContext context, LocalDate date) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.futureDateTitle),
        content: Text(l10n.futureDateMessage(formatDayDate(context, date))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.futureDateConfirm)),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Future<void> _pick(BuildContext context, WidgetRef ref, LocalDate current) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: current.toDateTime(),
      firstDate: DateTime(2000),
      lastDate: ref.read(todayProvider).addDays(365).toDateTime(),
    );
    if (picked != null && context.mounted) {
      await _goTo(context, ref, LocalDate.fromDateTime(picked));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final date = ref.watch(selectedDateProvider);
    return _SelectorBox(
      child: Row(
        children: [
          IconButton(
            key: DayPage.previousDayKey,
            tooltip: l10n.previousDay,
            icon: const Icon(Icons.chevron_left),
            onPressed: () => _goTo(context, ref, date.addDays(-1)),
          ),
          Expanded(
            child: InkWell(
              key: DayPage.dateSelectorKey,
              borderRadius: BorderRadius.circular(AppRadius.button),
              onTap: () => _pick(context, ref, date),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: Text(
                  formatDayDate(context, date),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ),
          ),
          IconButton(
            key: DayPage.nextDayKey,
            tooltip: l10n.nextDay,
            icon: const Icon(Icons.chevron_right),
            onPressed: () => _goTo(context, ref, date.addDays(1)),
          ),
        ],
      ),
    );
  }
}

/// The site name; tap to pick another active site.
class _SiteSelector extends ConsumerWidget {
  const _SiteSelector({required this.site});

  final Site site;

  Future<void> _pick(BuildContext context, WidgetRef ref) async {
    final sites = ref.read(sitesProvider).value ?? const [];
    final picked = await showModalBottomSheet<Site>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final option in sites.where((s) => !s.archived))
              ListTile(
                title: Text(option.name),
                subtitle: option.location == null ? null : Text(option.location!),
                trailing: option.id == site.id ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(context, option),
              ),
          ],
        ),
      ),
    );
    if (picked != null) await ref.read(selectedSiteIdProvider.notifier).select(picked.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    return _SelectorBox(
      child: InkWell(
        key: DayPage.siteSelectorKey,
        borderRadius: BorderRadius.circular(AppRadius.button),
        onTap: () => _pick(context, ref),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
          child: Row(
            children: [
              const Icon(Icons.location_on_outlined, color: AppColors.body),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: Text(site.name, style: textTheme.titleLarge)),
              const Icon(Icons.expand_more, color: AppColors.body),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectorBox extends StatelessWidget {
  const _SelectorBox({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.canvas,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: AppColors.hairline),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

/// "Sat, 26 Dec 2026": day before month, as Indian diaries write it.
String formatDayDate(BuildContext context, LocalDate date) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  return DateFormat('EEE, d MMM y', locale).format(date.toDateTime());
}
