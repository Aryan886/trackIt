import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';

/// The optional phone field of the contractor and vendor forms.
class PhoneField extends StatelessWidget {
  const PhoneField({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.phone,
      textInputAction: TextInputAction.done,
      decoration: InputDecoration(labelText: AppLocalizations.of(context).phoneLabel),
    );
  }
}
