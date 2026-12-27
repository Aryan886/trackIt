import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import 'contractors_screen.dart';
import 'materials_screen.dart';
import 'sites_screen.dart';
import 'trades_screen.dart';
import 'vendors_screen.dart';

/// The Manage tab: one row per pick list. Backup and storage join in a
/// later slice.
class ManageScreen extends StatelessWidget {
  const ManageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navManage)),
      body: ListView(
        children: [
          _ListRow(icon: Icons.location_on_outlined, title: l10n.manageSites, screen: const SitesScreen()),
          _ListRow(icon: Icons.inventory_2_outlined, title: l10n.manageMaterials, screen: const MaterialsScreen()),
          _ListRow(icon: Icons.engineering_outlined, title: l10n.manageTrades, screen: const TradesScreen()),
          _ListRow(icon: Icons.handshake_outlined, title: l10n.manageContractors, screen: const ContractorsScreen()),
          _ListRow(icon: Icons.storefront_outlined, title: l10n.manageVendors, screen: const VendorsScreen()),
        ],
      ),
    );
  }
}

/// A Manage row that opens one pick list's screen.
class _ListRow extends StatelessWidget {
  const _ListRow({required this.icon, required this.title, required this.screen});

  final IconData icon;
  final String title;
  final Widget screen;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen)),
    );
  }
}
