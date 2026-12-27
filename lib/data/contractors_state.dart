import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/contractor.dart';
import 'contractors_repository.dart';
import 'pick_list_state.dart';
import 'providers.dart';

/// Every contractor in order, archived included.
final contractorsProvider =
    AsyncNotifierProvider<ContractorsNotifier, List<Contractor>>(ContractorsNotifier.new);

class ContractorsNotifier extends PickListNotifier<Contractor, ContractorsRepository> {
  @override
  Provider<ContractorsRepository> get repositoryProvider => contractorsRepositoryProvider;

  Future<Contractor> add({required String name, String? tradeId, String? phone}) => change(
      () => repository.add(name: name, tradeId: tradeId, phone: phone));

  Future<void> edit(String id, {required String name, String? tradeId, String? phone}) => change(() =>
      repository.update(id, name: name, tradeId: tradeId, phone: phone));
}
