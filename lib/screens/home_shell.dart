import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/day_state.dart';
import '../data/providers.dart';
import '../l10n/generated/app_localizations.dart';
import 'log_screen.dart';
import 'manage_screen.dart';
import 'pending_screen.dart';
import 'placeholder_screen.dart';

/// The four bottom tabs, in order. Log is home.
enum HomeTab {
  log(Icons.edit_note_outlined, Icons.edit_note),
  overview(Icons.insights_outlined, Icons.insights),
  pending(Icons.pending_actions_outlined, Icons.pending_actions),
  manage(Icons.tune_outlined, Icons.tune);

  const HomeTab(this.icon, this.selectedIcon);

  final IconData icon;
  final IconData selectedIcon;

  /// Key on the tab's screen slot, for tests and state.
  ValueKey<String> get screenKey => ValueKey('screen-$name');

  String label(AppLocalizations l10n) => switch (this) {
        log => l10n.navLog,
        overview => l10n.navOverview,
        pending => l10n.navPending,
        manage => l10n.navManage,
      };
}

/// Bottom nav shell. Each tab keeps its state while another is shown.
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  HomeTab _tab = HomeTab.log;

  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Back in the foreground after midnight: move on to the new day.
    _lifecycle = AppLifecycleListener(onResume: () => ref.read(todayProvider.notifier).refresh());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final pending = visiblePending(ref.watch(pendingQuotationsProvider).value, ref.watch(hiddenEntriesProvider))
            ?.fold(0, (sum, group) => sum + group.entries.length) ??
        0;
    return Scaffold(
      body: IndexedStack(
        index: _tab.index,
        children: [
          for (final tab in HomeTab.values)
            KeyedSubtree(
              key: tab.screenKey,
              child: switch (tab) {
                HomeTab.log => const LogScreen(),
                HomeTab.pending => const PendingScreen(),
                HomeTab.manage => const ManageScreen(),
                _ => PlaceholderScreen(title: tab.label(l10n), icon: tab.icon),
              },
            ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab.index,
        onDestinationSelected: (index) => setState(() => _tab = HomeTab.values[index]),
        destinations: [
          for (final tab in HomeTab.values)
            NavigationDestination(
              icon: _badged(l10n, tab, Icon(tab.icon), pending),
              selectedIcon: _badged(l10n, tab, Icon(tab.selectedIcon), pending),
              label: tab.label(l10n),
            ),
        ],
      ),
    );
  }

  /// The Pending tab's icon carries the pending count; other tabs as is.
  static Widget _badged(AppLocalizations l10n, HomeTab tab, Widget icon, int pending) {
    if (tab != HomeTab.pending || pending == 0) return icon;
    return Semantics(
      label: l10n.pendingBadge(pending),
      child: Badge(label: Text('$pending'), child: icon),
    );
  }
}
