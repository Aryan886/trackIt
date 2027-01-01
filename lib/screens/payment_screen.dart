import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/day_state.dart';
import '../data/providers.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/attachment.dart';
import '../models/payment.dart';
import '../utils/money.dart';
import '../widgets/entry_form_parts.dart';
import '../widgets/entry_view_sheet.dart';
import '../widgets/payment_labels.dart';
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
        padding: formScrollPadding(context),
        child: PaymentForm(siteId: payment.siteId, date: payment.date, entry: entry),
      ),
    );
  }
}

/// Shows [entry] read-only, then opens it for editing on Edit. Delete goes through [deleteWithUndo].
Future<void> openPayment(BuildContext context, PaymentEntry entry) async {
  // Read before awaiting: the row that opened this leaves the tree while
  // its entry is hidden.
  final container = ProviderScope.containerOf(context, listen: false);
  final messenger = ScaffoldMessenger.of(context);
  final l10n = AppLocalizations.of(context);
  final payment = entry.payment;
  final view = await showEntryView(
    context,
    title: l10n.paymentRowTitle(entry.payeeName, formatPaise(payment.amountPaise)),
    owner: AttachmentOwner.payment,
    ownerId: payment.id,
    lines: [
      ...placeLines(context, container, payment.siteId, payment.date),
      (l10n.payeeLabel, [entry.payeeName, payeeKindLabel(l10n, payment.payee)].nonNulls.join(' · ')),
      (l10n.modeLabel, paymentModeLabel(l10n, payment.mode)),
      (l10n.upiId, payment.upiTransactionId),
      (l10n.viewNotes, payment.notes),
    ],
  );
  if (view == null || !context.mounted) return;
  final closed = view == EntryViewAction.delete
      ? PaymentEntryResult.deleted
      : await Navigator.push<PaymentEntryResult>(
          context,
          MaterialPageRoute(builder: (_) => PaymentScreen(entry: entry)),
        );
  if (closed != PaymentEntryResult.deleted) return;

  await deleteWithUndo(
    container: container,
    messenger: messenger,
    l10n: l10n,
    id: payment.id,
    delete: () async => container
        .read(paymentsRepositoryProvider)
        .delete(payment.id, await container.read(attachmentRepositoryProvider.future)),
    reload: () => container.read(dayPaymentsProvider((payment.siteId, payment.date)).future),
  );
}
