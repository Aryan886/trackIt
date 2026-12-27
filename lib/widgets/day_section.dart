import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/entry_kind.dart';
import '../theme/app_theme.dart';

/// The day page's section title for [kind].
String kindTitle(AppLocalizations l10n, EntryKind kind) => switch (kind) {
  EntryKind.workDone => l10n.kindWorkDone,
  EntryKind.labour => l10n.kindLabour,
  EntryKind.materials => l10n.kindMaterials,
  EntryKind.quotations => l10n.kindQuotations,
  EntryKind.bills => l10n.kindBills,
  EntryKind.payments => l10n.kindPayments,
};

/// The small grey icon that marks [kind] on Log and Overview.
IconData kindIcon(EntryKind kind) => switch (kind) {
  EntryKind.workDone => Icons.construction_outlined,
  EntryKind.labour => Icons.groups_outlined,
  EntryKind.materials => Icons.local_shipping_outlined,
  EntryKind.quotations => Icons.request_quote_outlined,
  EntryKind.bills => Icons.receipt_long_outlined,
  EntryKind.payments => Icons.payments_outlined,
};

/// A kind's subheader on the Overview: its icon, then its title.
class KindLabel extends StatelessWidget {
  const KindLabel({super.key, required this.kind});

  final EntryKind kind;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(kindIcon(kind), size: 16, color: AppColors.mute),
        const SizedBox(width: AppSpacing.xxs),
        Text(
          kindTitle(AppLocalizations.of(context), kind),
          style: Theme.of(context).textTheme.labelMedium?.copyWith(color: AppColors.mute),
        ),
      ],
    );
  }
}

/// One kind's section on the Log page: a header with the count and, when
/// [open] and there are entries, a body below it. Tapping the header calls
/// [onToggle]; empty sections stay one line and do not open.
class DaySection extends StatelessWidget {
  const DaySection({
    super.key,
    required this.kind,
    required this.count,
    this.body,
    required this.open,
    required this.onToggle,
  });

  final bool open;
  final VoidCallback onToggle;

  final Widget? body;

  static ValueKey<String> headerKey(EntryKind kind) =>
      ValueKey('section-header-${kind.name}');
  static ValueKey<String> bodyKey(EntryKind kind) =>
      ValueKey('section-body-${kind.name}');

  final EntryKind kind;
  final int count;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final empty = count == 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          key: headerKey(kind),
          onTap: empty ? null : onToggle,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: [
                Icon(kindIcon(kind), size: 20, color: AppColors.mute),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    kindTitle(l10n, kind),
                    style: textTheme.titleMedium?.copyWith(
                      color: empty ? AppColors.mute : null,
                    ),
                  ),
                ),
                Text(
                  '$count',
                  style: textTheme.titleMedium?.copyWith(color: AppColors.mute),
                ),
                if (!empty) ...[
                  const SizedBox(width: AppSpacing.xs),
                  Icon(
                    open ? Icons.expand_less : Icons.expand_more,
                    color: AppColors.mute,
                  ),
                ],
              ],
            ),
          ),
        ),
        if (!empty && open)
          Padding(
            key: bodyKey(kind),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child:
                body ??
                Text(l10n.sectionEntriesSoon, style: textTheme.bodyMedium),
          ),
        const Divider(height: 1, color: AppColors.hairline),
      ],
    );
  }
}
