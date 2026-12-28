import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/day_state.dart';
import '../data/providers.dart';
import '../l10n/generated/app_localizations.dart';
import 'log_screen.dart';
import 'manage_screen.dart';
import 'pending_screen.dart';
import 'overview_screen.dart';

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

/// The bottom tab on show. Starts on Log each launch.
final homeTabProvider = NotifierProvider<HomeTabNotifier, HomeTab>(HomeTabNotifier.new);

class HomeTabNotifier extends Notifier<HomeTab> {
  @override
  HomeTab build() => HomeTab.log;

  void select(HomeTab tab) => state = tab;
}

/// Bottom nav shell. Each tab keeps its state while another is shown.
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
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
    final tab = ref.watch(homeTabProvider);
    return Scaffold(
      body: IndexedStack(
        index: tab.index,
        children: [
          for (final slot in HomeTab.values)
            KeyedSubtree(
              key: slot.screenKey,
              child: switch (slot) {
                HomeTab.log => const LogScreen(),
                HomeTab.overview => const OverviewScreen(),
                HomeTab.pending => const PendingScreen(),
                HomeTab.manage => tab == HomeTab.manage ? const ManageScreen() : const SizedBox.shrink(),
              },
            ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab.index,
        onDestinationSelected: (index) => ref.read(homeTabProvider.notifier).select(HomeTab.values[index]),
        destinations: [
          for (final tab in HomeTab.values)
            NavigationDestination(
              icon: tab == HomeTab.pending ? _PendingBadge(Icon(tab.icon)) : Icon(tab.icon),
              selectedIcon: tab == HomeTab.pending ? _PendingBadge(Icon(tab.selectedIcon)) : Icon(tab.selectedIcon),
              label: tab.label(l10n),
            ),
        ],
      ),
    );
  }
}

/// [icon] with the pending-quotation count, when there is any.
class _PendingBadge extends ConsumerWidget {
  const _PendingBadge(this.icon);

  final Widget icon;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(pendingCountProvider);
    if (count == 0) return icon;
    return Semantics(
      label: AppLocalizations.of(context).pendingBadge(count),
      child: Badge(label: Text('$count'), child: icon),
    );
  }
}
