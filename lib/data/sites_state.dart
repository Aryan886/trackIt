import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/site.dart';
import 'pick_list_state.dart';
import 'providers.dart';
import 'sites_repository.dart';

/// Every site in order, archived included.
final sitesProvider = AsyncNotifierProvider<SitesNotifier, List<Site>>(SitesNotifier.new);

class SitesNotifier extends PickListNotifier<Site, SitesRepository> {
  @override
  Provider<SitesRepository> get repositoryProvider => sitesRepositoryProvider;

  Future<Site> add({required String name, String? location}) =>
      change(() => repository.add(name: name, location: location));

  Future<void> edit(String id, {required String name, String? location}) =>
      change(() => repository.update(id, name: name, location: location));
}

/// The site the engineer last picked, remembered in preferences.
final selectedSiteIdProvider =
    NotifierProvider<SelectedSiteId, String?>(SelectedSiteId.new);

class SelectedSiteId extends Notifier<String?> {
  @override
  String? build() => ref.read(lastUsedProvider).siteId;

  Future<void> select(String id) {
    state = id;
    return ref.read(lastUsedProvider).setSiteId(id);
  }
}

/// The site the day page shows: last-used if still active, else the first
/// active one. Null data means no active site, so the Log tab asks for one.
final activeSiteProvider = Provider<AsyncValue<Site?>>((ref) {
  final lastUsedId = ref.watch(selectedSiteIdProvider);
  return ref.watch(sitesProvider).whenData((sites) => pickActiveSite(sites, lastUsedId: lastUsedId));
});
