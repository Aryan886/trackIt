import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/building_material.dart';
import '../models/local_date.dart';
import 'material_entry_form.dart';
import 'material_grid_screen.dart';

/// The material grid; tapping a material opens its entry sheet at [siteId],
/// starting on [date]. A date picked on a sheet carries to the next one.
class AddMaterialScreen extends StatefulWidget {
  const AddMaterialScreen({super.key, required this.siteId, required this.date});

  final String siteId;
  final LocalDate date;

  @override
  State<AddMaterialScreen> createState() => _AddMaterialScreenState();
}

class _AddMaterialScreenState extends State<AddMaterialScreen> {
  late LocalDate _date = widget.date;

  Future<void> _log(BuildContext context, BuildingMaterial material) async {
    final result = await MaterialEntryForm.showSheet(
      context,
      siteId: widget.siteId,
      date: _date,
      material: material,
      onDateChanged: (date) => _date = date,
    );
    if (!context.mounted) return;
    if (result == MaterialEntryResult.saved) {
      Navigator.pop(context);
    } else if (result == MaterialEntryResult.savedAddAnother) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).materialSaved(material.name))));
    }
  }

  @override
  Widget build(BuildContext context) => MaterialGridScreen(onPick: _log);
}
