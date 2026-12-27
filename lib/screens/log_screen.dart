import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/sites_state.dart';
import '../l10n/generated/app_localizations.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/share_in_listener.dart';
import 'day_page.dart';
import 'site_form.dart';

/// The Log tab: the day page, or the Add site form while no site is active.
class LogScreen extends ConsumerWidget {
  const LogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Match on the kept value, so a reload after a sites write keeps the
    // day page mounted instead of flashing the spinner.
    final site = ref.watch(activeSiteProvider);
    return ShareInListener(builder: (pending) => switch (site) {
      AsyncValue(value: final site?) => DayPage(site: site),
      AsyncValue(hasValue: true) => _FirstSite(pending),
      AsyncError() => const Scaffold(body: LoadErrorState()),
      _ => const Scaffold(body: Center(child: CircularProgressIndicator())),
    });
  }
}

/// Shown on first launch, or when every site is archived: nothing else on
/// the Log tab works without a site.
class _FirstSite extends ConsumerWidget {
  const _FirstSite(this.pending);

  final bool pending;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.s2xl),
          children: [
            Text(l10n.firstSiteTitle, style: textTheme.displayMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(pending ? l10n.billNeedsSite : l10n.firstSiteMessage, style: textTheme.bodyLarge),
            const SizedBox(height: AppSpacing.s2xl),
            SiteForm(
              onSave: (name, location) async {
                final site = await ref.read(sitesProvider.notifier).add(name: name, location: location);
                await ref.read(selectedSiteIdProvider.notifier).select(site.id);
              },
            ),
          ],
        ),
      ),
    );
  }
}
