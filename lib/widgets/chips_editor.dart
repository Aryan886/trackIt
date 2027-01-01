import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/app_theme.dart';
import '../utils/names.dart';

/// An editable row of chips with a field to add one, for a material's
/// units and size / grade chips. [group] names the editor in its keys.
///
/// With [onSelect], tapping a chip selects it and the [selected] chip
/// can be removed only when [allowRemoveSelected] is enabled.
class ChipsEditor extends StatefulWidget {
  const ChipsEditor({
    super.key,
    required this.group,
    required this.label,
    required this.inputLabel,
    required this.values,
    required this.onChanged,
    this.selected,
    this.allowRemoveSelected = false,
    this.onSelect,
    this.helperText,
    this.errorText,
    this.controller,
  });

  static ValueKey<String> inputKey(String group) => ValueKey('chips-$group-input');
  static ValueKey<String> addKey(String group) => ValueKey('chips-$group-add');
  static ValueKey<String> removeKey(String group, String value) => ValueKey('chips-$group-remove-$value');

  final String group;
  final String label;
  final String inputLabel;
  final List<String> values;
  final ValueChanged<List<String>> onChanged;
  final String? selected;
  final bool allowRemoveSelected;
  final ValueChanged<String>? onSelect;
  final String? helperText;
  final String? errorText;

  /// The add field's text. Pass one to read a chip that was typed but not
  /// added yet; otherwise the editor keeps its own.
  final TextEditingController? controller;

  @override
  State<ChipsEditor> createState() => _ChipsEditorState();
}

class _ChipsEditorState extends State<ChipsEditor> {
  late final _ownInput = widget.controller == null ? TextEditingController() : null;
  TextEditingController get _input => widget.controller ?? _ownInput!;

  @override
  void dispose() {
    _ownInput?.dispose();
    super.dispose();
  }

  /// Adds the typed chip; a blank or duplicate one is dropped.
  void _add() {
    widget.onChanged(tidyChips([...widget.values, _input.text]));
    _input.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label, style: textTheme.titleSmall),
        if (widget.helperText case final help?)
          Text(help, style: textTheme.bodySmall?.copyWith(color: AppColors.body)),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final value in widget.values)
              InputChip(
                label: Text(value),
                selected: value == widget.selected,
                onSelected: widget.onSelect == null ? null : (_) => widget.onSelect!(value),
                deleteIcon: Icon(Icons.close, key: ChipsEditor.removeKey(widget.group, value), size: 18),
                onDeleted: value == widget.selected && !widget.allowRemoveSelected
                    ? null
                    : () => widget.onChanged([...widget.values]..remove(value)),
              ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: TextField(
                key: ChipsEditor.inputKey(widget.group),
                controller: _input,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _add(),
                decoration: InputDecoration(labelText: widget.inputLabel, errorText: widget.errorText),
              ),
            ),
            TextButton(key: ChipsEditor.addKey(widget.group), onPressed: _add, child: Text(l10n.addChip)),
          ],
        ),
      ],
    );
  }
}
