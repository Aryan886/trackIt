import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/quotation.dart';
import '../theme/app_theme.dart';
import '../utils/money.dart';
import '../utils/quantity.dart';

/// The day page's Quotations body: a row per quotation.
class QuotationRows extends StatelessWidget {
  const QuotationRows({super.key, required this.entries, required this.onOpen});

  static ValueKey<String> rowKey(String id) => ValueKey('quotation-row-$id');

  final List<QuotationEntry> entries;
  final ValueChanged<QuotationEntry> onOpen;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final entry in entries) QuotationRow(entry: entry, onTap: () => onOpen(entry), key: rowKey(entry.quotation.id)),
      ],
    );
  }
}

/// "Cement · 200 bags", then size · vendor · rate · amount · incl. GST, or a
/// "Rate pending" tag. [subtitle] replaces the details line, as on the
/// Pending tab.
class QuotationRow extends StatelessWidget {
  const QuotationRow({super.key, required this.entry, required this.onTap, this.subtitle});

  final QuotationEntry entry;
  final VoidCallback onTap;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final quotation = entry.quotation;
    final rate = quotation.ratePaise;
    final details = subtitle ??
        [
          quotation.spec,
          entry.vendorName,
          if (rate != null) l10n.ratePerUnit(formatPaise(rate), quotation.unit),
          if (quotation.amountPaise case final amount?) formatPaise(amount),
          if (quotation.gstIncluded == true) l10n.gstIncludedShort,
        ].nonNulls.join(' · ');
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.materialRowTitle(entry.materialName, formatQuantity(quotation.quantity), quotation.unit),
                      style: textTheme.titleSmall,
                    ),
                    if (details.isNotEmpty)
                      Text(
                        details,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyMedium?.copyWith(color: AppColors.body),
                      ),
                  ],
                ),
              ),
              if (quotation.isPending) ...[
                const SizedBox(width: AppSpacing.md),
                OutlineTag(label: l10n.ratePending, icon: Icons.schedule),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A small outlined tag with an icon and a word.
class OutlineTag extends StatelessWidget {
  const OutlineTag({super.key, required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: AppSpacing.xxs),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.hairline),
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.ink),
          const SizedBox(width: AppSpacing.xxs),
          Text(label, style: Theme.of(context).textTheme.labelMedium),
        ],
      ),
    );
  }
}
