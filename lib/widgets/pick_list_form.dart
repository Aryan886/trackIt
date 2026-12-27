import 'package:flutter/material.dart';

import '../data/pick_list_errors.dart';
import '../l10n/generated/app_localizations.dart';
import '../theme/app_theme.dart';

/// The form every pick-list item is added and edited with: a name field,
/// the list's own [fields] below it, and a Save button.
///
/// [onSave] writes the item; a [BlankNameException] or
/// [DuplicateNameException] it throws is shown under the name field, any
/// other failure as a snackbar.
class PickListForm extends StatefulWidget {
  const PickListForm({
    super.key,
    required this.nameLabel,
    required this.nameTaken,
    required this.onSave,
    this.initialName = '',
    this.fields = const [],
  });

  static const nameFieldKey = ValueKey('pick-list-name');

  final String nameLabel;

  /// The error for a name another item already has.
  final String Function(String name) nameTaken;
  final Future<void> Function(String name) onSave;
  final String initialName;
  final List<Widget> fields;

  @override
  State<PickListForm> createState() => PickListFormState();
}

class PickListFormState extends State<PickListForm> {
  late final _name = TextEditingController(text: widget.initialName);
  String? _nameError;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (_saving) return;
    final l10n = AppLocalizations.of(context);
    setState(() {
      _saving = true;
      _nameError = null;
    });
    try {
      await widget.onSave(_name.text);
    } on BlankNameException {
      _nameError = l10n.nameRequired;
    } on DuplicateNameException catch (e) {
      _nameError = widget.nameTaken(e.name);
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
          key: PickListForm.nameFieldKey,
          controller: _name,
          autofocus: widget.initialName.isEmpty,
          textCapitalization: TextCapitalization.words,
          textInputAction: widget.fields.isEmpty ? TextInputAction.done : TextInputAction.next,
          onSubmitted: widget.fields.isEmpty ? (_) => save() : null,
          decoration: InputDecoration(labelText: widget.nameLabel, errorText: _nameError),
        ),
        for (final field in widget.fields) ...[const SizedBox(height: AppSpacing.lg), field],
        const SizedBox(height: AppSpacing.s2xl),
        FilledButton(onPressed: _saving ? null : save, child: Text(l10n.save)),
      ],
    );
  }
}
