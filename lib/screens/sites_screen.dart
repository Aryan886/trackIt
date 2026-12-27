import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/sites_state.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/site.dart';
import '../theme/app_theme.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/empty_state.dart';
import '../widgets/manage_list.dart';
import 'site_form.dart';

/// Manage > Sites: add, edit, archive, reorder.
class SitesScreen extends ConsumerWidget {
  const SitesScreen({super.key});

  void _openEditor(BuildContext context, [Site? site]) {
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => SiteEditScreen(site: site)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final notifier = ref.read(sitesProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.manageSites)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(context),
        icon: const Icon(Icons.add),
        label: Text(l10n.addSite),
      ),
      body: switch (ref.watch(sitesProvider)) {
        AsyncValue(value: final sites?) => ManageList<Site>(
            items: sites,
            idOf: (s) => s.id,
            titleOf: (s) => s.name,
            subtitleOf: (s) => s.location,
            isArchived: (s) => s.archived,
            onTap: (s) => _openEditor(context, s),
            onReorder: (ordered) => notifier.reorder([for (final s in ordered) s.id]),
            onUnarchive: (s) => notifier.setArchived(s.id, archived: false),
            emptyMessage: l10n.sitesEmpty,
          ),
        AsyncError() => const LoadErrorState(),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

/// Add a site ([site] null) or edit one: rename, archive, delete.
class SiteEditScreen extends ConsumerWidget {
  const SiteEditScreen({super.key, this.site});

  final Site? site;

  Future<void> _delete(BuildContext context, WidgetRef ref, Site site) async {
    final notifier = ref.read(sitesProvider.notifier);
    final deleted = await confirmDeleteOrArchive(
      context,
      name: site.name,
      isUsed: () => notifier.isUsed(site.id),
      delete: () => notifier.delete(site.id),
      archive: () => notifier.setArchived(site.id, archived: true),
    );
    if (deleted && context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final notifier = ref.read(sitesProvider.notifier);
    final site = this.site;
    return Scaffold(
      appBar: AppBar(title: Text(site == null ? l10n.addSite : l10n.editSite)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.s2xl),
        children: [
          SiteForm(
            initialName: site?.name ?? '',
            initialLocation: site?.location,
            onSave: (name, location) async {
              await (site == null
                  ? notifier.add(name: name, location: location)
                  : notifier.edit(site.id, name: name, location: location));
              if (context.mounted) Navigator.pop(context);
            },
          ),
          if (site != null) ...[
            const SizedBox(height: AppSpacing.md),
            OutlinedButton(
              onPressed: () async {
                await notifier.setArchived(site.id, archived: !site.archived);
                if (context.mounted) Navigator.pop(context);
              },
              child: Text(site.archived ? l10n.unarchive : l10n.archive),
            ),
            const SizedBox(height: AppSpacing.md),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              onPressed: () => _delete(context, ref, site),
              child: Text(l10n.delete),
            ),
          ],
        ],
      ),
    );
  }
}
