import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/trade.dart';
import 'pick_list_state.dart';
import 'providers.dart';
import 'trades_repository.dart';

/// Every trade in order, archived included.
final tradesProvider = AsyncNotifierProvider<TradesNotifier, List<Trade>>(TradesNotifier.new);

class TradesNotifier extends PickListNotifier<Trade, TradesRepository> {
  @override
  Provider<TradesRepository> get repositoryProvider => tradesRepositoryProvider;

  Future<Trade> add({required String name}) =>
      change(() => repository.add(name: name));

  Future<void> edit(String id, {required String name}) =>
      change(() => repository.update(id, name: name));
}
