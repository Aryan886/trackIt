import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/building_material.dart';
import 'materials_repository.dart';
import 'pick_list_state.dart';
import 'providers.dart';

/// Every material in order, archived included.
final materialsProvider =
    AsyncNotifierProvider<MaterialsNotifier, List<BuildingMaterial>>(MaterialsNotifier.new);

class MaterialsNotifier extends PickListNotifier<BuildingMaterial, MaterialsRepository> {
  @override
  Provider<MaterialsRepository> get repositoryProvider => materialsRepositoryProvider;

  Future<BuildingMaterial> add({
    required String name,
    required String defaultUnit,
    required List<String> units,
    List<String> specs = const [],
  }) =>
      change(() => repository.add(name: name, defaultUnit: defaultUnit, units: units, specs: specs));

  Future<void> edit(
    String id, {
    required String name,
    required String defaultUnit,
    required List<String> units,
    List<String> specs = const [],
  }) =>
      change(() => repository.update(id, name: name, defaultUnit: defaultUnit, units: units, specs: specs));
}
