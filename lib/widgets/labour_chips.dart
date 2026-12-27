import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/app_theme.dart';

/// A day's labour as one line of chips, "Mason 2", "Helper 2", like a
/// diary line. The whole row is one tap target.
class LabourChips extends StatelessWidget {
  const LabourChips({super.key, required this.counts, required this.onTap});

  /// Trade name and count, in trade order.
  final List<(String, int)> counts;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = Theme.of(context).textTheme.bodyMedium;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.button),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: SizedBox(
          width: double.infinity,
          child: Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final (trade, count) in counts)
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.hairline),
                    borderRadius: BorderRadius.circular(AppRadius.button),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xxs),
                    child: Text(l10n.labourCount(trade, count), style: style),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
