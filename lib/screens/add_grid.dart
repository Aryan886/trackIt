import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/entry_kind.dart';
import '../theme/app_theme.dart';

/// The "+" sheet: six large buttons, one per entry kind. Labour and Work
/// done read "Edit" once the day has one.
class AddGrid extends StatelessWidget {
  const AddGrid({super.key, required this.counts});

  /// The day's entry counts, for the "Edit" labels.
  final Map<EntryKind, int> counts;

  /// Opens the sheet. Resolves to the kind tapped, or null if dismissed.
  static Future<EntryKind?> show(BuildContext context, Map<EntryKind, int> counts) {
    return showModalBottomSheet<EntryKind>(
      context: context,
      showDragHandle: true,
      builder: (context) => AddGrid(counts: counts),
    );
  }

  String _label(AppLocalizations l10n, EntryKind kind) {
    final editing = kind.onePerDay && (counts[kind] ?? 0) > 0;
    return switch (kind) {
      EntryKind.materials => l10n.addMaterial,
      EntryKind.labour => editing ? l10n.editLabour : l10n.addLabour,
      EntryKind.workDone => editing ? l10n.editWorkDone : l10n.addWorkDone,
      EntryKind.quotations => l10n.addQuotation,
      EntryKind.bills => l10n.addBill,
      EntryKind.payments => l10n.addPayment,
    };
  }

  static IconData _icon(EntryKind kind) => switch (kind) {
        EntryKind.materials => Icons.inventory_2_outlined,
        EntryKind.labour => Icons.groups_outlined,
        EntryKind.workDone => Icons.construction_outlined,
        EntryKind.quotations => Icons.request_quote_outlined,
        EntryKind.bills => Icons.receipt_long_outlined,
        EntryKind.payments => Icons.payments_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.lg),
        mainAxisSpacing: AppSpacing.md,
        crossAxisSpacing: AppSpacing.md,
        children: [
          for (final kind in EntryKind.addGridOrder)
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.all(AppSpacing.xs),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
              ),
              onPressed: () => Navigator.pop(context, kind),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(_icon(kind), size: AppIconSize.large),
                  const SizedBox(height: AppSpacing.xs),
                  Text(_label(l10n, kind), textAlign: TextAlign.center),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
