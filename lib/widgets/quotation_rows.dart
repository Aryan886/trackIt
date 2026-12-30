import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/quotation.dart';
import '../theme/app_theme.dart';
import '../utils/money.dart';
import '../utils/quantity.dart';
import '../utils/quotation_labels.dart';
import 'outline_tag.dart';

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
        for (final entry in entries)
          QuotationRow(
            entry: entry,
            onTap: () => onOpen(entry),
            key: rowKey(entry.quotation.id),
          ),
      ],
    );
  }
}

String quotationTitle(QuotationEntry entry) {
  final quote = entry.quotation;
  return [
    entry.categoryName,
    if (quote.quantity case final quantity?)
      [formatQuantity(quantity), quote.unit].nonNulls.join(' '),
  ].join(' · ');
}

String quotationRate(AppLocalizations labels, Quotation quote) {
  final rate = quote.ratePaise;
  if (rate == null) return labels.ratePending;
  final unit = quote.unit;
  if (unit != null && quote.pricingMethod == PricingMethod.unit) {
    return labels.ratePerUnit(formatPaise(rate), unit);
  }
  return formatPaise(rate);
}

/// "Cement · 200 bags", then size · vendor · rate · amount · incl. GST, or a
/// "Rate pending" tag. [subtitle] replaces the details line, as on the
/// Pending tab.
class QuotationRow extends StatelessWidget {
  const QuotationRow({
    super.key,
    required this.entry,
    required this.onTap,
    this.subtitle,
  });

  final QuotationEntry entry;
  final VoidCallback onTap;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final quotation = entry.quotation;
    final rate = quotation.ratePaise;
    final details =
        subtitle ??
        [
          quotation.spec,
          entry.partyName,
          if (rate != null) quotationRate(l10n, quotation),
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
                    Text(quotationTitle(entry), style: textTheme.titleSmall),
                    Text(
                      [
                        quotationType(l10n, quotation),
                        pricingLabel(l10n, quotation),
                      ].nonNulls.join(' · '),
                      style: textTheme.bodySmall,
                    ),
                    if (details.isNotEmpty)
                      Text(
                        details,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.body,
                        ),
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
