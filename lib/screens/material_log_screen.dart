import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/day_state.dart';
import '../data/materials_state.dart';
import '../data/providers.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/attachment.dart';
import '../models/material_log.dart';
import '../utils/quantity.dart';
import '../widgets/empty_state.dart';
import '../widgets/entry_form_parts.dart';
import '../widgets/entry_view_sheet.dart';
import '../widgets/material_type.dart';
import '../widgets/undo_delete.dart';
import 'material_entry_form.dart';

/// Edits a saved material entry: every field, its date and site included,
/// plus Delete.
class MaterialLogScreen extends ConsumerWidget {
  const MaterialLogScreen({super.key, required this.entry});

  static const deleteKey = ValueKey('material-delete');

  final MaterialLogEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final log = entry.log;
    final materials = ref.watch(materialsProvider);
    final material = materials.value?.where((m) => m.id == log.materialId).firstOrNull;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.editMaterialEntry),
        actions: [
          IconButton(
            key: deleteKey,
            tooltip: l10n.delete,
            icon: const Icon(Icons.delete_outline),
            onPressed: () => Navigator.pop(context, MaterialEntryResult.deleted),
          ),
        ],
      ),
      body: material == null
          ? (materials.hasError || materials.hasValue
                ? const LoadErrorState()
                : const Center(child: CircularProgressIndicator()))
          : SingleChildScrollView(
              padding: formScrollPadding(context),
              child: MaterialEntryForm(siteId: log.siteId, date: log.date, material: material, entry: entry),
            ),
    );
  }
}

/// Shows [entry] read-only, then opens it for editing on Edit. Delete goes through [deleteWithUndo], which
/// removes the row and its photos once the Undo snackbar closes.
Future<void> openMaterialLog(BuildContext context, MaterialLogEntry entry) async {
  // Read before awaiting: the row that opened this leaves the tree while
  // its entry is hidden.
  final container = ProviderScope.containerOf(context, listen: false);
  final messenger = ScaffoldMessenger.of(context);
  final l10n = AppLocalizations.of(context);
  final log = entry.log;
  final view = await showEntryView(
    context,
    title: l10n.materialRowTitle(entry.materialName, formatQuantity(log.quantity), log.unit),
    lines: [
      ...placeLines(context, container, log.siteId, log.date),
      (l10n.viewType, materialTypeLabel(l10n, log.type)),
      (l10n.viewSize, log.spec),
      (l10n.supplierLabel, entry.vendorName),
      (l10n.viewRemarks, log.remarks),
    ],
    owner: AttachmentOwner.materialLog,
    ownerId: log.id,
  );
  if (view == null || !context.mounted) return;
  final result = view == EntryViewAction.delete
      ? MaterialEntryResult.deleted
      : await Navigator.push<MaterialEntryResult>(
          context,
          MaterialPageRoute(builder: (_) => MaterialLogScreen(entry: entry)),
        );
  if (result != MaterialEntryResult.deleted) return;

  await deleteWithUndo(
    container: container,
    messenger: messenger,
    l10n: l10n,
    id: log.id,
    delete: () async {
      final attachments = await container.read(attachmentRepositoryProvider.future);
      await attachments.deleteOwner(AttachmentOwner.materialLog, log.id);
    },
    reload: () => container.read(dayMaterialLogsProvider((log.siteId, log.date)).future),
  );
}
