import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/sites_state.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/site.dart';
import 'pick_list_screen.dart';
import 'site_form.dart';

/// Manage > Sites: add, edit, archive, reorder.
class SitesScreen extends StatelessWidget {
  const SitesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PickListScreen<Site>(
      provider: sitesProvider,
      title: l10n.manageSites,
      addLabel: l10n.addSite,
      emptyMessage: l10n.sitesEmpty,
      subtitleOf: (site) => site.location,
      editor: (site) => SiteEditScreen(site: site),
    );
  }
}

/// Add a site ([site] null) or edit one: rename, archive, delete.
class SiteEditScreen extends ConsumerWidget {
  const SiteEditScreen({super.key, this.site});

  final Site? site;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final notifier = ref.read(sitesProvider.notifier);
    final site = this.site;
    return PickListEditScreen<Site>(
      provider: sitesProvider,
      item: site,
      title: site == null ? l10n.addSite : l10n.editSite,
      form: SiteForm(
        initialName: site?.name ?? '',
        initialLocation: site?.location,
        onSave: (name, location) async {
          await (site == null
              ? notifier.add(name: name, location: location)
              : notifier.edit(site.id, name: name, location: location));
          if (context.mounted) Navigator.pop(context);
        },
      ),
    );
  }
}
