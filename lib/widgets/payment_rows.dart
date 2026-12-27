import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/entry_enums.dart';
import '../models/payee.dart';
import '../models/payment.dart';
import '../theme/app_theme.dart';
import '../utils/money.dart';

/// The chip and row word for [mode].
String paymentModeLabel(AppLocalizations l10n, PaymentMode mode) => switch (mode) {
  PaymentMode.cash => l10n.modeCash,
  PaymentMode.upi => l10n.modeUpi,
  PaymentMode.cheque => l10n.modeCheque,
  PaymentMode.bank => l10n.modeBank,
};

/// "Contractor" or "Vendor"; null for a typed name.
String? payeeKindLabel(AppLocalizations l10n, Payee payee) => switch (payee) {
  ContractorPayee() => l10n.payeeContractor,
  VendorPayee() => l10n.payeeVendor,
  NamedPayee() => null,
};

/// The day page's Payments body: a row per payment, then a day total once
/// there are two or more.
class PaymentRows extends StatelessWidget {
  const PaymentRows({super.key, required this.entries, required this.onOpen});

  static const totalKey = ValueKey('payment-day-total');
  static ValueKey<String> rowKey(String id) => ValueKey('payment-row-$id');

  final List<PaymentEntry> entries;
  final ValueChanged<PaymentEntry> onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final total = entries.fold<int>(0, (sum, entry) => sum + entry.payment.amountPaise);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final entry in entries) _PaymentRow(entry: entry, onTap: () => onOpen(entry), key: rowKey(entry.payment.id)),
        if (entries.length > 1)
          Padding(
            key: totalKey,
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Row(
              children: [
                Expanded(child: Text(l10n.dayTotal, style: textTheme.labelMedium?.copyWith(color: AppColors.mute))),
                Text(formatPaise(total), style: textTheme.titleSmall),
              ],
            ),
          ),
      ],
    );
  }
}

/// "Ramesh Patil · ₹5,000.00", then payee kind · mode · notes.
class _PaymentRow extends StatelessWidget {
  const _PaymentRow({super.key, required this.entry, required this.onTap});

  final PaymentEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final payment = entry.payment;
    final details = [
      payeeKindLabel(l10n, payment.payee),
      paymentModeLabel(l10n, payment.mode),
      payment.notes,
    ].nonNulls.join(' · ');
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(l10n.paymentRowTitle(entry.payeeName, formatPaise(payment.amountPaise)), style: textTheme.titleSmall),
              Text(
                details,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyMedium?.copyWith(color: AppColors.body),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
