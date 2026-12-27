import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/building_material.dart';
import '../models/local_date.dart';
import '../widgets/material_grid.dart';
import 'material_entry_form.dart';

/// The material grid; tapping a material opens its entry sheet for [date]
/// at [siteId].
class AddMaterialScreen extends StatelessWidget {
  const AddMaterialScreen({super.key, required this.siteId, required this.date});

  final String siteId;
  final LocalDate date;

  Future<void> _log(BuildContext context, BuildingMaterial material) async {
    final result = await MaterialEntryForm.showSheet(context, siteId: siteId, date: date, material: material);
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
