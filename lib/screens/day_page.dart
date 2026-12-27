import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/day_state.dart';
import '../data/log_sections.dart';
import '../data/overview_state.dart';
import '../models/date_range.dart';
import '../data/providers.dart';
import '../data/sites_state.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/entry_kind.dart';
import '../models/local_date.dart';
import '../models/site.dart';
import '../theme/app_theme.dart';
import '../widgets/bill_row.dart';
import '../widgets/day_section.dart';
import '../widgets/log_date_picker.dart';
import '../widgets/material_rows.dart';
import '../widgets/payment_rows.dart';
import '../widgets/quotation_rows.dart';
import '../widgets/work_note_row.dart';
import 'add_grid.dart';
import 'add_material_screen.dart';
import 'add_quotation_screen.dart';
import 'bill_screen.dart';
import 'home_shell.dart';
import 'labour_sheet.dart';
import 'material_log_screen.dart';
import 'payment_form.dart';
import 'payment_screen.dart';
import 'quotation_screen.dart';
import 'work_done_screen.dart';

/// Today at one site: the today line, the site selector and a section per
/// entry kind. Other days are seen in Overview.
class DayPage extends ConsumerWidget {
  const DayPage({super.key, required this.site});

  static const siteSelectorKey = ValueKey('site-selector');
  static const addButtonKey = ValueKey('add-entry');

  final Site site;

  Future<void> _openAddGrid(BuildContext context, LocalDate date, Map<EntryKind, int> counts) async {
    final kind = await AddGrid.show(context, counts);
    if (kind == null || !context.mounted) return;
    if (kind == EntryKind.bills) {
      await openBill(context, site, date);
      return;
    }
    if (kind == EntryKind.workDone) {
      await openWorkDone(context, site, date);
      return;
    }
    if (kind == EntryKind.labour) {
      await LabourSheet.show(context, site.id, date);
      return;
    }
    if (kind == EntryKind.materials) {
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => AddMaterialScreen(siteId: site.id, date: date),
        ),
      );
      return;
    }
    if (kind == EntryKind.quotations) {
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => AddQuotationScreen(siteId: site.id, date: date),
        ),
      );
      return;
    }
    if (kind == EntryKind.payments) {
      await PaymentForm.showSheet(context, siteId: site.id, date: date);
      return;
    }
    // Each kind's form arrives with its own slice.
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).comingSoon)));
  }

  /// The Log page shows only today, so an entry saved onto another day says
  /// where it went, with View to see it in Overview.
  void _offerView(BuildContext context, WidgetRef ref, EntrySaved saved) {
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.savedToDate(formatLogDate(context, saved.date))),
        action: SnackBarAction(
          label: l10n.savedToDateView,
          onPressed: () {
            ref.read(overviewChoiceProvider.notifier)
              ..custom(DateRange(saved.date, saved.date))
              ..site(saved.siteId);
            ref.read(homeTabProvider.notifier).select(HomeTab.overview);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final date = ref.watch(todayProvider);
    final open = ref.watch(openSectionsProvider);
    ref.listen(entrySavedProvider, (_, saved) {
      if (saved == null) return;
      if (saved.date != date) {
        _offerView(context, ref, saved);
      } else if (saved.siteId == site.id) {
        ref.read(openSectionsProvider.notifier).open(saved.kind);
      }
    });
    final note = ref.watch(workNoteProvider((site.id, date))).value;
    final hidden = ref.watch(hiddenEntriesProvider);
    final counts = {
      ...?ref.watch(dayCountsProvider((site.id, date))).value,
      if (note != null) EntryKind.workDone: hidden.contains(note.id) ? 0 : 1,
    };
    // Entries waiting on Undo are left out of the rows and the count.
    final dayBills = ref.watch(dayBillsProvider((site.id, date)));
    if (dayBills.hasError) debugPrint('Loading bills failed: ${dayBills.error}');
    final bills = dayBills.value?.where((bill) => !hidden.contains(bill.id)).toList();
    final materials = ref
        .watch(dayMaterialLogsProvider((site.id, date)))
        .value
        ?.where((entry) => !hidden.contains(entry.log.id))
        .toList();
    final quotations = ref
        .watch(dayQuotationsProvider((site.id, date)))
        .value
        ?.where((entry) => !hidden.contains(entry.quotation.id))
        .toList();
    final payments = ref
        .watch(dayPaymentsProvider((site.id, date)))
        .value
        ?.where((entry) => !hidden.contains(entry.payment.id))
        .toList();
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        key: addButtonKey,
        tooltip: AppLocalizations.of(context).addEntry,
        onPressed: () => _openAddGrid(context, date, counts),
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
                  Text(
                    AppLocalizations.of(context).todayLine(formatLogDate(context, date)),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(color: AppColors.body),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  _SiteSelector(site: site),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: AppSpacing.fabClearance),
                children: [
                  for (final kind in EntryKind.values)
                    DaySection(
                      kind: kind,
                      open: open.contains(kind),
                      onToggle: () => ref.read(openSectionsProvider.notifier).toggle(kind),
                      count: switch (kind) {
                        EntryKind.bills when bills != null => bills.length,
                        EntryKind.materials when materials != null => materials.length,
                        EntryKind.quotations when quotations != null => quotations.length,
                        EntryKind.payments when payments != null => payments.length,
                        _ => counts[kind] ?? 0,
                      },
                      body: switch (kind) {
                        EntryKind.bills when dayBills.hasError => Text(AppLocalizations.of(context).loadErrorTitle),
                        EntryKind.bills when bills != null => Column(
                          children: [
                            for (final bill in bills)
                              BillRow(
                                bill: bill,
                                onTap: () => openBill(context, site, date, bill: bill),
                              ),
                          ],
                        ),
                        EntryKind.workDone when note != null => WorkNoteRow(
                          note: note,
                          onTap: () => openWorkDone(context, site, date, view: true),
                        ),
                        EntryKind.labour => LabourRows(siteId: site.id, date: date),
                        EntryKind.materials when materials != null => MaterialRows(
                          entries: materials,
                          onOpen: (entry) => openMaterialLog(context, entry),
                        ),
                        EntryKind.quotations when quotations != null => QuotationRows(
                          entries: quotations,
                          onOpen: (entry) => openQuotation(context, entry),
                        ),
                        EntryKind.payments when payments != null => PaymentRows(
                          entries: payments,
                          onOpen: (entry) => openPayment(context, entry),
                        ),
                        _ => null,
                      },
                    ),
                ],
              ),
            ),
          ],
        ),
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
