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

/// One kind's section on the day page: a header with the count and, only
/// when there are entries, a body below it. Empty sections stay one line.
class DaySection extends StatelessWidget {
  const DaySection({super.key, required this.kind, required this.count});

  static ValueKey<String> headerKey(EntryKind kind) => ValueKey('section-header-${kind.name}');
  static ValueKey<String> bodyKey(EntryKind kind) => ValueKey('section-body-${kind.name}');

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
        Padding(
          key: headerKey(kind),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  kindTitle(l10n, kind),
                  style: textTheme.titleMedium?.copyWith(color: empty ? AppColors.mute : null),
                ),
              ),
              Text('$count', style: textTheme.titleMedium?.copyWith(color: AppColors.mute)),
            ],
          ),
        ),
        if (!empty)
          Padding(
            key: bodyKey(kind),
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.md),
            // Entry rows arrive with each kind's slice.
            child: Text(l10n.sectionEntriesSoon, style: textTheme.bodyMedium),
          ),
        const Divider(height: 1, color: AppColors.hairline),
      ],
    );
  }
}
