import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../widgets/pick_list_form.dart';

/// Name and location fields for adding or editing a site, with a Save button.
/// Errors show as [PickListForm] describes.
class SiteForm extends StatefulWidget {
  const SiteForm({
    super.key,
    required this.onSave,
    this.initialName = '',
    this.initialLocation,
  });

  static const locationFieldKey = ValueKey('site-location');

  final Future<void> Function(String name, String? location) onSave;
  final String initialName;
  final String? initialLocation;

  @override
  State<SiteForm> createState() => _SiteFormState();
}

class _SiteFormState extends State<SiteForm> {
  final _form = GlobalKey<PickListFormState>();
  late final _location = TextEditingController(text: widget.initialLocation);

  @override
  void dispose() {
    _location.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PickListForm(
      key: _form,
      nameLabel: l10n.siteNameLabel,
      nameTaken: l10n.siteNameTaken,
      initialName: widget.initialName,
      onSave: (name) => widget.onSave(name, _location.text),
      fields: [
        TextField(
          key: SiteForm.locationFieldKey,
          controller: _location,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _form.currentState?.save(),
          decoration: InputDecoration(labelText: l10n.siteLocationLabel),
        ),
      ],
    );
  }
}
