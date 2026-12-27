import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/material_log.dart';
import '../theme/app_theme.dart';
import '../utils/quantity.dart';
import 'material_type.dart';

/// The day page's Materials body: a row per entry, then the day's totals
/// when some material, type and unit has two or more entries.
class MaterialRows extends StatelessWidget {
  const MaterialRows({super.key, required this.entries, required this.onOpen});

  static const totalsKey = ValueKey('material-totals');
  static ValueKey<String> rowKey(String id) => ValueKey('material-row-$id');
  static ValueKey<String> photoCountKey(String id) => ValueKey('material-photos-$id');

  final List<MaterialLogEntry> entries;

  /// Opens an entry for editing.
  final ValueChanged<MaterialLogEntry> onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final totals = dayMaterialTotals(entries);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final entry in entries) _MaterialRow(entry: entry, onTap: () => onOpen(entry)),
        if (totals.isNotEmpty)
          Padding(
            key: totalsKey,
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.dayTotal, style: textTheme.labelMedium?.copyWith(color: AppColors.mute)),
                for (final total in totals)
                  Text(
                    l10n.materialTotalLine(
                      total.materialName,
                      materialTypeLabel(l10n, total.type),
                      formatQuantity(total.quantity),
                      total.unit,
                    ),
                    style: textTheme.bodyMedium?.copyWith(color: AppColors.body),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Type tag, "Cement · 50 bags", then size · supplier · remarks, and the
/// photo count when there are photos.
class _MaterialRow extends StatelessWidget {
  const _MaterialRow({required this.entry, required this.onTap});

  final MaterialLogEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final log = entry.log;
    final details = [log.spec, entry.vendorName, log.remarks].nonNulls.join(' · ');
    return InkWell(
      key: MaterialRows.rowKey(log.id),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Row(
            children: [
              _TypeTag(label: materialTypeLabel(l10n, log.type), icon: materialTypeIcon(log.type)),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.materialRowTitle(entry.materialName, formatQuantity(log.quantity), log.unit),
                      style: textTheme.titleSmall,
                    ),
                    if (details.isNotEmpty)
                      Text(
                        details,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyMedium?.copyWith(color: AppColors.body),
                      ),
                  ],
                ),
              ),
              if (entry.photoCount > 0)
                Semantics(
                  key: MaterialRows.photoCountKey(log.id),
                  label: l10n.photoCount(entry.photoCount),
                  excludeSemantics: true,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.photo_camera_outlined, size: 18, color: AppColors.body),
                      const SizedBox(width: AppSpacing.xxs),
                      Text('${entry.photoCount}', style: textTheme.bodyMedium?.copyWith(color: AppColors.body)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// An outlined tag with an icon and a word, so the type never rests on
/// colour alone.
class _TypeTag extends StatelessWidget {
  const _TypeTag({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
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
          Flexible(
            child: Text(label, style: Theme.of(context).textTheme.labelMedium, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}
