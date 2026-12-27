import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/vendor.dart';
import 'pick_list_state.dart';
import 'providers.dart';
import 'vendors_repository.dart';

/// Every vendor in order, archived included.
final vendorsProvider = AsyncNotifierProvider<VendorsNotifier, List<Vendor>>(VendorsNotifier.new);

class VendorsNotifier extends PickListNotifier<Vendor, VendorsRepository> {
  @override
  Provider<VendorsRepository> get repositoryProvider => vendorsRepositoryProvider;

  Future<Vendor> add({required String name, String? phone}) =>
      change(() => repository.add(name: name, phone: phone));

  Future<void> edit(String id, {required String name, String? phone}) =>
      change(() => repository.update(id, name: name, phone: phone));
}
