import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/day_state.dart';
import '../data/materials_state.dart';
import '../data/providers.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/quotation.dart';
import '../widgets/empty_state.dart';
import '../utils/money.dart';
import '../models/attachment.dart';
import '../widgets/quotation_rows.dart';
import '../utils/quotation_labels.dart';
import '../widgets/entry_form_parts.dart';
import '../widgets/entry_view_sheet.dart';
import '../widgets/undo_delete.dart';
import 'quotation_form.dart';

/// Edits a saved quotation: every field, its date and site included, plus
/// Delete.
class QuotationScreen extends ConsumerWidget {
  const QuotationScreen({super.key, required this.entry});

  static const deleteKey = ValueKey('quotation-delete');

  final QuotationEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final quotation = entry.quotation;
    final materials = ref.watch(materialsProvider);
    final material = materials.value
        ?.where((m) => m.id == quotation.materialId)
        .firstOrNull;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.editQuotation),
        actions: [
          IconButton(
            key: deleteKey,
            tooltip: l10n.delete,
            icon: const Icon(Icons.delete_outline),
            onPressed: () => Navigator.pop(
              context,
              const QuotationFormResult(QuotationEntryResult.deleted),
            ),
          ),
        ],
      ),
      body: !quotation.isLabour && material == null
          ? (materials.hasError || materials.hasValue
                ? const LoadErrorState()
                : const Center(child: CircularProgressIndicator()))
          : SingleChildScrollView(
              padding: formScrollPadding(context),
              child: QuotationForm(
                siteId: quotation.siteId,
                date: quotation.date,
                material: material,
                entry: entry,
              ),
            ),
    );
  }
}

/// Shows [entry] read-only, then opens it for editing on Edit. Delete goes through [deleteWithUndo].
Future<void> openQuotation(
  BuildContext context,
  QuotationEntry entry, {
  bool edit = false,
}) async {
  // Read before awaiting: the row that opened this leaves the tree while
  // its entry is hidden.
  final container = ProviderScope.containerOf(context, listen: false);
  final messenger = ScaffoldMessenger.of(context);
  final l10n = AppLocalizations.of(context);
  final quotation = entry.quotation;
  final rate = quotation.ratePaise;
  final view = edit
      ? EntryViewAction.edit
      : await showEntryView(
          context,
          title: quotationTitle(entry),
          lines: [
            ...placeLines(context, container, quotation.siteId, quotation.date),
            (l10n.viewType, quotationType(l10n, quotation)),
            (l10n.workDescription, quotation.description),
            (l10n.pricingMethod, pricingLabel(l10n, quotation)),
            (l10n.viewSize, quotation.spec),
            (
              quotation.isLabour ? l10n.viewContractor : l10n.vendorLabel,
              entry.partyName,
            ),
            (
              l10n.viewRate,
              rate == null
                  ? l10n.ratePending
                  : [
                      quotationRate(l10n, quotation),
                      if (quotation.gstIncluded == true) l10n.gstIncludedShort,
                    ].join(' · '),
            ),
            (
              l10n.viewAmount,
              switch (quotation.amountPaise) {
                final amount? => formatPaise(amount),
                null => null,
              },
            ),
            (l10n.viewRemarks, quotation.remarks),
          ],
          owner: AttachmentOwner.quotation,
          ownerId: quotation.id,
        );
  if (view == null || !context.mounted) return;
  final deleted =
      view == EntryViewAction.delete ||
      (await Navigator.push<QuotationFormResult>(
            context,
            MaterialPageRoute(builder: (_) => QuotationScreen(entry: entry)),
          ))?.result ==
          QuotationEntryResult.deleted;
  if (!deleted) return;

  await deleteWithUndo(
    container: container,
    messenger: messenger,
    l10n: l10n,
    id: quotation.id,
    delete: () async {
      final attachments = await container.read(
        attachmentRepositoryProvider.future,
      );
      await container
          .read(quotationsRepositoryProvider)
          .delete(quotation.id, attachments: attachments);
    },
    reload: () => container.read(
      dayQuotationsProvider((quotation.siteId, quotation.date)).future,
    ),
  );
}
