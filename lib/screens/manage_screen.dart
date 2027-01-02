import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/contractors_state.dart';
import '../data/day_state.dart';
import '../data/entry_refresh.dart';
import '../data/materials_state.dart';
import '../data/overview_state.dart';
import '../data/providers.dart';
import '../data/sites_state.dart';
import '../data/trades_state.dart';
import '../data/vendors_state.dart';
import '../data/work_categories.dart';
import '../l10n/generated/app_localizations.dart';
import '../utils/file_size.dart';
import 'contractors_screen.dart';
import 'materials_screen.dart';
import 'sites_screen.dart';
import 'trades_screen.dart';
import 'vendors_screen.dart';
import 'work_categories_screen.dart';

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
          _ListRow(icon: Icons.construction, title: l10n.workCategories, screen: const WorkCategoriesScreen()),
          const Divider(),
          const _BackupSection(),
        ],
      ),
    );
  }
}

final _storageProvider = FutureProvider.autoDispose<int>((ref) async {
  final service = ref.watch(backupServiceProvider);
  await ref.watch(attachmentRepositoryProvider.future);
  return service.storageBytes();
});

class _BackupSection extends ConsumerStatefulWidget {
  const _BackupSection();

  @override
  ConsumerState<_BackupSection> createState() => _BackupSectionState();
}

class _BackupSectionState extends ConsumerState<_BackupSection> {
  bool busy = false;

  Future<bool> _confirm(String title, String message, String action) async {
    if (!mounted) return false;
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(AppLocalizations.of(context).cancel),
              ),
              FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(action)),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _backup() async {
    final labels = AppLocalizations.of(context);
    final shared = await ref
        .read(backupServiceProvider)
        .backup(
          (needed, free) => _confirm(
            labels.exportLow,
            labels.backupSpace(formatFileSize(needed), formatFileSize(free)),
            labels.exportContinue,
          ),
        );
    if (shared && mounted) await ref.read(lastUsedProvider).setLastBackup(ref.read(clockProvider)());
  }

  Future<void> _restore() async {
    final labels = AppLocalizations.of(context);
    final service = ref.read(backupServiceProvider);
    final zip = await service.pickBackup();
    if (zip == null) return;
    try {
      if (!await _confirm(labels.restore, labels.restoreWarning, labels.replaceAll)) return;
      await service.restore(zip);
    } finally {
      await service.releasePick(zip);
    }
    if (!mounted) return;
    ref.invalidate(sitesProvider);
    ref.invalidate(materialsProvider);
    ref.invalidate(tradesProvider);
    ref.invalidate(workCategoriesProvider);
    ref.invalidate(contractorsProvider);
    ref.invalidate(vendorsProvider);
    ref.invalidate(overviewChoiceProvider);
    ref.invalidate(labourCountsProvider);
    refreshEntries(ref.invalidate);
    PaintingBinding.instance.imageCache.clear();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(labels.restoreDone)));
  }

  Future<void> _withProgress(Future<void> Function() action, String failure) async {
    if (busy) return;
    busy = true;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final progress = DialogRoute<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const PopScope(canPop: false, child: Center(child: CircularProgressIndicator())),
    );
    navigator.push(progress);
    try {
      await ref.read(attachmentRepositoryProvider.future);
      if (mounted) await action();
    } catch (error, stack) {
      debugPrint('Backup or restore failed: $error\n$stack');
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text(failure)));
      }
    } finally {
      if (progress.isActive) navigator.removeRoute(progress);
      busy = false;
      if (mounted) {
        ref.invalidate(_storageProvider);
        setState(() {});
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context);
    final storage = ref.watch(_storageProvider);
    final date = ref.watch(lastUsedProvider).lastBackup;
    final pending = ref.watch(hiddenEntriesProvider).isNotEmpty;
    return Column(
      children: [
        ListTile(
          title: Text(labels.storageUsed),
          trailing: storage.when(
            data: (bytes) => Text(formatFileSize(bytes)),
            loading: () => const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)),
            error: (error, _) {
              debugPrint('Could not read storage: $error');
              return Text(labels.storageUnknown);
            },
          ),
        ),
        ListTile(
          title: Text(labels.lastBackup),
          trailing: Text(date == null ? labels.backupNever : MaterialLocalizations.of(context).formatShortDate(date)),
        ),
        ListTile(
          leading: const Icon(Icons.backup_outlined),
          title: Text(labels.backup),
          subtitle: Text(labels.proofBackup),
          onTap: pending ? null : () => _withProgress(_backup, labels.backupFailed),
        ),
        ListTile(
          leading: const Icon(Icons.restore),
          title: Text(labels.restore),
          onTap: pending ? null : () => _withProgress(_restore, labels.restoreFailed),
        ),
      ],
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
