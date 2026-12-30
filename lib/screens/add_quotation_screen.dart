import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/local_date.dart';
import 'quotation_form.dart';
import 'quotation_picker.dart';

class AddQuotationScreen extends StatelessWidget {
  const AddQuotationScreen({super.key, required this.siteId, required this.date, this.shared = const []});

  final String siteId;
  final LocalDate date;
  final List<String> shared;

  Future<void> _quote(BuildContext context, {required bool labour}) async {
    final category = labour ? await pickWorkCategory(context) : null;
    if (!context.mounted || (labour && category == null)) return;
    final material = labour ? null : await pickQuotationMaterial(context);
    if (!context.mounted || (!labour && material == null)) return;
    QuotationNeed? need;
    while (context.mounted) {
      final closed = await QuotationForm.showSheet(
        context,
        siteId: need?.siteId ?? siteId,
        date: date,
        material: material,
        category: category,
        need: need,
        shared: need == null ? shared : const [],
      );
      if (!context.mounted || closed == null) return;
      if (closed.result != QuotationEntryResult.savedAddAnother) {
        Navigator.pop(context);
        return;
      }
      need = closed.need;
      final labels = AppLocalizations.of(context);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(labour ? labels.labourQuoteSaved : labels.quotationSaved)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(labels.quotationType)),
      body: ListView(
        children: [
          for (final labour in [true, false])
            ListTile(
              leading: Icon(labour ? Icons.construction : Icons.inventory_2_outlined),
              title: Text(labour ? labels.labourQuotationType : labels.materialQuotationType),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _quote(context, labour: labour),
            ),
        ],
      ),
    );
  }
}
