import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/building_material.dart';
import '../models/local_date.dart';
import '../widgets/material_grid.dart';
import 'quotation_form.dart';

/// The material grid; tapping a material opens its quotation sheet for
/// [date] at [siteId]. Save + add another vendor reopens the sheet for the
/// same need.
class AddQuotationScreen extends StatelessWidget {
  const AddQuotationScreen({super.key, required this.siteId, required this.date});

  final String siteId;
  final LocalDate date;

  Future<void> _quote(BuildContext context, BuildingMaterial material) async {
    QuotationNeed? need;
    while (context.mounted) {
      final closed = await QuotationForm.showSheet(context, siteId: siteId, date: date, material: material, need: need);
      if (!context.mounted || closed == null) return;
      if (closed.result != QuotationEntryResult.savedAddAnother) {
        Navigator.pop(context);
        return;
      }
      need = closed.need;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).quotationSaved)));
    }
  }

  @override
  Widget build(BuildContext context) => MaterialGridScreen(onPick: _quote);
}
