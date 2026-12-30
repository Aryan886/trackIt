import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/day_state.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/quotation.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/outline_tag.dart';
import '../widgets/log_date_picker.dart';
import '../widgets/quotation_rows.dart';
import 'fill_rate_sheet.dart';
import 'quotation_screen.dart';

/// Every pending quotation across sites and dates, grouped by site (the
/// site with the oldest pending quote first), rows oldest first.
class PendingScreen extends ConsumerWidget {
  const PendingScreen({super.key});

  static ValueKey<String> groupKey(String siteName) =>
      ValueKey('pending-group-$siteName');
  static ValueKey<String> rowKey(String id) => ValueKey('pending-row-$id');

  Future<void> _fill(BuildContext context, QuotationEntry entry) async {
    if (entry.quotation.isLabour ||
        entry.quotation.quantity == null ||
        entry.quotation.unit == null) {
      await openQuotation(context, entry, edit: true);
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    if (await FillRateSheet.show(context, entry) == true) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.rateFilled)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final failed = ref.watch(
      pendingQuotationsProvider.select((pending) => pending.hasError),
    );
    final groups = ref.watch(visiblePendingProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.pendingTitle)),
      body: switch (groups) {
        null when failed => const LoadErrorState(),
        null => const Center(child: CircularProgressIndicator()),
        [] => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s2xl),
            child: Text(l10n.pendingEmpty, textAlign: TextAlign.center, style: textTheme.bodyLarge),
          ),
        ),
        final groups => ListView(
          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
          children: [
            for (final group in groups) ...[
              Padding(
                key: groupKey(group.siteName),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.xs,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(group.siteName, style: textTheme.titleMedium),
                    ),
                    Text(
                      '${group.entries.length}',
                      style: textTheme.titleMedium?.copyWith(
                        color: AppColors.mute,
                      ),
                    ),
                    if (group.archived) ...[
                      const SizedBox(width: AppSpacing.xs),
                      OutlineTag(
                        label: l10n.archivedTag,
                        icon: Icons.inventory_outlined,
                      ),
                    ],
                  ],
                ),
              ),
              for (final entry in group.entries)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: QuotationRow(
                    key: rowKey(entry.quotation.id),
                    entry: entry,
                    subtitle: l10n.pendingRowDate(
                      formatLogDate(context, entry.quotation.date),
                      [
                        entry.partyName ??
                            (entry.quotation.isLabour
                                ? l10n.noContractorYet
                                : l10n.noVendorYet),
                        entry.quotation.spec,
                      ].nonNulls.join(' · '),
                    ),
                    onTap: () => _fill(context, entry),
                  ),
                ),
              const Divider(height: 1, color: AppColors.hairline),
            ],
          ],
        ),
      },
    );
  }
}
