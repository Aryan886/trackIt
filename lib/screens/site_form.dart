import 'package:flutter/material.dart';

import '../data/pick_list_errors.dart';
import '../l10n/generated/app_localizations.dart';
import '../theme/app_theme.dart';

/// Name and location fields for adding or editing a site, with a Save button.
///
/// [onSave] writes the site; a [BlankNameException] or
/// [DuplicateNameException] it throws is shown under the name field.
class SiteForm extends StatefulWidget {
  const SiteForm({
    super.key,
    required this.onSave,
    this.initialName = '',
    this.initialLocation,
  });

  static const nameFieldKey = ValueKey('site-name');
  static const locationFieldKey = ValueKey('site-location');

  final Future<void> Function(String name, String? location) onSave;
  final String initialName;
  final String? initialLocation;

  @override
  State<SiteForm> createState() => _SiteFormState();
}

class _SiteFormState extends State<SiteForm> {
  late final _name = TextEditingController(text: widget.initialName);
  late final _location = TextEditingController(text: widget.initialLocation);
  String? _nameError;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _saving = true;
      _nameError = null;
    });
    try {
      await widget.onSave(_name.text, _location.text);
    } on BlankNameException {
      _nameError = l10n.nameRequired;
    } on DuplicateNameException catch (e) {
      _nameError = l10n.siteNameTaken(e.name);
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.saveFailed)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: SiteForm.nameFieldKey,
          controller: _name,
          autofocus: widget.initialName.isEmpty,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(labelText: l10n.siteNameLabel, errorText: _nameError),
        ),
        const SizedBox(height: AppSpacing.lg),
        TextField(
          key: SiteForm.locationFieldKey,
          controller: _location,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _save(),
          decoration: InputDecoration(labelText: l10n.siteLocationLabel),
        ),
        const SizedBox(height: AppSpacing.s2xl),
        FilledButton(onPressed: _saving ? null : _save, child: Text(l10n.save)),
      ],
    );
  }
}
