import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import 'sites_screen.dart';

/// The Manage tab: one row per pick list. Materials, trades, contractors
/// and vendors join Sites in a later slice; backup and storage after that.
class ManageScreen extends StatelessWidget {
  const ManageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navManage)),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.location_on_outlined),
            title: Text(l10n.manageSites),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const SitesScreen()),
            ),
          ),
        ],
      ),
    );
  }
}
