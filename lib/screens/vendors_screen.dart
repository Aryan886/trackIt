import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/vendors_state.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/vendor.dart';
import '../widgets/phone_field.dart';
import '../widgets/pick_list_form.dart';
import 'pick_list_screen.dart';

/// Manage > Vendors: add, rename, archive, reorder.
class VendorsScreen extends StatelessWidget {
  const VendorsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PickListScreen<Vendor>(
      provider: vendorsProvider,
      title: l10n.manageVendors,
      addLabel: l10n.addVendor,
      emptyMessage: l10n.vendorsEmpty,
      subtitleOf: (vendor) => vendor.phone,
      editor: (vendor) => VendorEditScreen(vendor: vendor),
    );
  }
}

/// Add a vendor ([vendor] null) or edit one: name and phone. Adding pops
/// with the new [Vendor].
class VendorEditScreen extends ConsumerStatefulWidget {
  const VendorEditScreen({super.key, this.vendor});

  static const phoneFieldKey = ValueKey('vendor-phone');

  final Vendor? vendor;

  @override
  ConsumerState<VendorEditScreen> createState() => _VendorEditScreenState();
}

class _VendorEditScreenState extends ConsumerState<VendorEditScreen> {
  late final _phone = TextEditingController(text: widget.vendor?.phone);

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save(String name) async {
    final notifier = ref.read(vendorsProvider.notifier);
    final vendor = widget.vendor;
    // A new vendor goes back to the caller, so an entry can pick it.
    Vendor? added;
    if (vendor == null) {
      added = await notifier.add(name: name, phone: _phone.text);
    } else {
      await notifier.edit(vendor.id, name: name, phone: _phone.text);
    }
    if (mounted) Navigator.pop(context, added);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final vendor = widget.vendor;
    return PickListEditScreen<Vendor>(
      provider: vendorsProvider,
      item: vendor,
      title: vendor == null ? l10n.addVendor : l10n.editVendor,
      form: PickListForm(
        nameLabel: l10n.vendorNameLabel,
        nameTaken: l10n.vendorNameTaken,
        initialName: vendor?.name ?? '',
        onSave: _save,
        fields: [PhoneField(key: VendorEditScreen.phoneFieldKey, controller: _phone)],
      ),
    );
  }
}
