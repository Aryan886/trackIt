import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/pick_list_item.dart';
import 'pick_list_repository.dart';

/// One pick list's items in order, archived included. Each change writes
/// through [repository], then reloads the list.
///
/// Subclasses add the list's own add and edit methods through [change].
abstract class PickListNotifier<T extends PickListItem, R extends PickListRepository<T>>
    extends AsyncNotifier<List<T>> {
  Provider<R> get repositoryProvider;

  R get repository => ref.read(repositoryProvider);

  @override
  Future<List<T>> build() => ref.watch(repositoryProvider).all();

  /// Runs [write], then reloads the list before returning its result.
  Future<V> change<V>(Future<V> Function() write) async {
    final result = await write();
    ref.invalidateSelf();
    await future;
    return result;
  }

  Future<void> setArchived(String id, {required bool archived}) =>
      change(() => repository.setArchived(id, archived: archived));

  /// Shows the new order at once (the dragged row must not snap back), then
  /// saves it. A failed write reloads the stored order.
  Future<void> reorder(List<String> ids) async {
    if (state.value case final items?) {
      final byId = {for (final item in items) item.id: item};
      state = AsyncData([for (final id in ids) byId[id]!]);
    }
    try {
      await repository.reorder(ids);
    } catch (_) {
      ref.invalidateSelf();
      rethrow;
    }
  }

  Future<bool> isUsed(String id) => repository.isUsed(id);

  Future<void> delete(String id) => change(() => repository.delete(id));
}
