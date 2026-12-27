import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../widgets/empty_state.dart';

/// Stand-in for a tab whose real screen comes in a later slice.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({super.key, required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: EmptyState(
          icon: icon,
          title: title,
          message: AppLocalizations.of(context).placeholderMessage,
        ),
      ),
    );
  }
}
