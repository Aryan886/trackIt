import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/day_state.dart';
import '../data/providers.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/payment.dart';
import '../theme/app_theme.dart';
import '../widgets/undo_delete.dart';
import 'payment_form.dart';

/// Edits a saved payment: every field, its date and site included, plus
/// Delete.
class PaymentScreen extends StatelessWidget {
  const PaymentScreen({super.key, required this.entry});

  static const deleteKey = ValueKey('payment-delete');

  final PaymentEntry entry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final payment = entry.payment;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.editPayment),
        actions: [
          IconButton(
            key: deleteKey,
            tooltip: l10n.delete,
            icon: const Icon(Icons.delete_outline),
            onPressed: () => Navigator.pop(context, PaymentEntryResult.deleted),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: PaymentForm(siteId: payment.siteId, date: payment.date, entry: entry),
      ),
    );
  }
}

/// Opens [entry] for editing. Delete goes through [deleteWithUndo].
Future<void> openPayment(BuildContext context, PaymentEntry entry) async {
  // Read before awaiting: the row that opened this leaves the tree while
  // its entry is hidden.
  final container = ProviderScope.containerOf(context, listen: false);
  final messenger = ScaffoldMessenger.of(context);
  final l10n = AppLocalizations.of(context);
  final closed = await Navigator.push<PaymentEntryResult>(
    context,
    MaterialPageRoute(builder: (_) => PaymentScreen(entry: entry)),
  );
  if (closed != PaymentEntryResult.deleted) return;

  final payment = entry.payment;
  await deleteWithUndo(
    container: container,
    messenger: messenger,
    l10n: l10n,
    id: payment.id,
    delete: () => container.read(paymentsRepositoryProvider).delete(payment.id),
    reload: () => container.read(dayPaymentsProvider((payment.siteId, payment.date)).future),
  );
}
