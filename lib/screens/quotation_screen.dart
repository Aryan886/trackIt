import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/day_state.dart';
import '../data/materials_state.dart';
import '../data/providers.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/quotation.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state.dart';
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
    final material = materials.value?.where((m) => m.id == quotation.materialId).firstOrNull;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.editQuotation),
        actions: [
          IconButton(
            key: deleteKey,
            tooltip: l10n.delete,
            icon: const Icon(Icons.delete_outline),
            onPressed: () => Navigator.pop(context, const QuotationFormResult(QuotationEntryResult.deleted)),
          ),
        ],
      ),
      body: material == null
          ? (materials.hasError || materials.hasValue
                ? const LoadErrorState()
                : const Center(child: CircularProgressIndicator()))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: QuotationForm(siteId: quotation.siteId, date: quotation.date, material: material, entry: entry),
            ),
    );
  }
}

/// Opens [entry] for editing. Delete goes through [deleteWithUndo].
Future<void> openQuotation(BuildContext context, QuotationEntry entry) async {
  // Read before awaiting: the row that opened this leaves the tree while
  // its entry is hidden.
  final container = ProviderScope.containerOf(context, listen: false);
  final messenger = ScaffoldMessenger.of(context);
  final l10n = AppLocalizations.of(context);
  final closed = await Navigator.push<QuotationFormResult>(
    context,
    MaterialPageRoute(builder: (_) => QuotationScreen(entry: entry)),
  );
  if (closed?.result != QuotationEntryResult.deleted) return;

  final quotation = entry.quotation;
  await deleteWithUndo(
    container: container,
    messenger: messenger,
    l10n: l10n,
    id: quotation.id,
    delete: () => container.read(quotationsRepositoryProvider).delete(quotation.id),
    reload: () => container.read(dayQuotationsProvider((quotation.siteId, quotation.date)).future),
  );
}
