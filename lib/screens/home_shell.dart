import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import 'placeholder_screen.dart';

/// The four bottom tabs. Log is home. Each tab keeps its state while
/// another is shown.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tabs = [
      (key: 'log', label: l10n.navLog, icon: Icons.edit_note_outlined, selected: Icons.edit_note),
      (key: 'overview', label: l10n.navOverview, icon: Icons.insights_outlined, selected: Icons.insights),
      (key: 'pending', label: l10n.navPending, icon: Icons.pending_actions_outlined, selected: Icons.pending_actions),
      (key: 'manage', label: l10n.navManage, icon: Icons.tune_outlined, selected: Icons.tune),
    ];
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          for (final tab in tabs)
            KeyedSubtree(
              key: ValueKey('screen-${tab.key}'),
              child: PlaceholderScreen(title: tab.label, icon: tab.icon),
            ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: [
          for (final tab in tabs)
            NavigationDestination(icon: Icon(tab.icon), selectedIcon: Icon(tab.selected), label: tab.label),
        ],
      ),
    );
  }
}
