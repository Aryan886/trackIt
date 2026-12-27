import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/vendors_state.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/pick_list_item.dart';
import '../models/vendor.dart';
import '../screens/vendors_screen.dart';
import '../theme/app_theme.dart';

/// None, each active vendor (plus [selectedId] if archived), then
/// "+ Add vendor", which opens the vendor form and picks the new vendor.
class VendorChips extends ConsumerWidget {
  const VendorChips({super.key, required this.selectedId, required this.onSelected, this.keyPrefix = 'vendor'});

  final String? selectedId;
  final ValueChanged<String?> onSelected;

  /// Prefixes the chips' keys, so each form's chips can be found apart.
  final String keyPrefix;

  /// The chip for vendor [id]; null is "None".
  static ValueKey<String> chipKey(String prefix, String? id) => ValueKey('$prefix-vendor-${id ?? 'none'}');
  static ValueKey<String> newVendorKey(String prefix) => ValueKey('$prefix-new-vendor');

  Future<void> _newVendor(BuildContext context) async {
    final vendor = await Navigator.push<Vendor>(context, MaterialPageRoute(builder: (_) => const VendorEditScreen()));
    if (vendor != null) onSelected(vendor.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final vendors = pickable(ref.watch(vendorsProvider).value ?? const <Vendor>[], keepId: selectedId);
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: [
        ChoiceChip(
          key: chipKey(keyPrefix, null),
          label: Text(l10n.supplierNone),
          selected: selectedId == null,
          onSelected: (_) => onSelected(null),
        ),
        for (final vendor in vendors)
          ChoiceChip(
            key: chipKey(keyPrefix, vendor.id),
            label: Text(vendor.name),
            selected: vendor.id == selectedId,
            onSelected: (_) => onSelected(vendor.id),
          ),
        ActionChip(
          key: newVendorKey(keyPrefix),
          avatar: const Icon(Icons.add, size: 18),
          label: Text(l10n.addVendor),
          onPressed: () => _newVendor(context),
        ),
      ],
    );
  }
}
