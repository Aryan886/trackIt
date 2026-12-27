import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/site.dart';
import 'providers.dart';

/// Every site in order, archived included. Each change writes through the
/// repository, then reloads the list.
final sitesProvider = AsyncNotifierProvider<SitesNotifier, List<Site>>(SitesNotifier.new);

class SitesNotifier extends AsyncNotifier<List<Site>> {
  @override
  Future<List<Site>> build() => ref.watch(sitesRepositoryProvider).all();

  Future<T> _change<T>(Future<T> Function() write) async {
    final result = await write();
    ref.invalidateSelf();
    await future;
    return result;
  }

  Future<Site> add({required String name, String? location}) =>
      _change(() => ref.read(sitesRepositoryProvider).add(name: name, location: location));

  Future<void> edit(String id, {required String name, String? location}) =>
      _change(() => ref.read(sitesRepositoryProvider).update(id, name: name, location: location));

  Future<void> setArchived(String id, {required bool archived}) =>
      _change(() => ref.read(sitesRepositoryProvider).setArchived(id, archived: archived));

  /// Shows the new order at once (the dragged row must not snap back), then
  /// saves it. A failed write reloads the stored order.
  Future<void> reorder(List<String> ids) async {
    if (state.value case final sites?) {
      final byId = {for (final site in sites) site.id: site};
      state = AsyncData([for (final id in ids) byId[id]!]);
    }
    try {
      await ref.read(sitesRepositoryProvider).reorder(ids);
    } catch (_) {
      ref.invalidateSelf();
      rethrow;
    }
  }

  Future<bool> isUsed(String id) => ref.read(sitesRepositoryProvider).isUsed(id);

  Future<void> delete(String id) => _change(() => ref.read(sitesRepositoryProvider).delete(id));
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
