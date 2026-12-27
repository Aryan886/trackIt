import 'dart:convert';

import '../models/building_material.dart';
import '../utils/names.dart';
import 'pick_list_repository.dart';

/// The material has no unit left once its chips are tidied.
class NoUnitsException implements Exception {
  const NoUnitsException();
}

/// Reads and writes the `materials` pick list.
class MaterialsRepository extends PickListRepository<BuildingMaterial> {
  MaterialsRepository(super.db)
    : super(
        table: 'materials',
        references: const [
          (table: 'material_logs', column: 'material_id'),
          (table: 'quotations', column: 'material_id'),
        ],
        fromRow: BuildingMaterial.fromRow,
      );

  /// Adds a custom material at the end of the list. Throws
  /// [BlankNameException], [DuplicateNameException] or [NoUnitsException].
  Future<BuildingMaterial> add({
    required String name,
    required String defaultUnit,
    required List<String> units,
    List<String> specs = const [],
  }) => insertItem(name, {
    ...materialChipColumns(defaultUnit, units, specs),
    'is_builtin': 0,
  });

  /// Renames a material and replaces its units and size chips. Entries keep
  /// the unit they were saved with. Throws like [add].
  Future<void> update(
    String id, {
    required String name,
    required String defaultUnit,
    required List<String> units,
    List<String> specs = const [],
  }) => updateItem(id, name, materialChipColumns(defaultUnit, units, specs));
}

/// A material's chip columns, tidied and without duplicates. Throws
/// [NoUnitsException] when no unit is left, and [ArgumentError] when
/// [defaultUnit] is not one of [units].
Map<String, Object?> materialChipColumns(
  String defaultUnit,
  List<String> units,
  List<String> specs,
) {
  final unitChips = tidyChips(units);
  if (unitChips.isEmpty) throw const NoUnitsException();
  final defaultChip = unitChips
      .where((u) => nameKey(u) == nameKey(defaultUnit))
      .firstOrNull;
  if (defaultChip == null) {
    throw ArgumentError.value(defaultUnit, 'defaultUnit', 'not one of the units');
  }
  return {
    'default_unit': defaultChip,
    'unit_options': jsonEncode(unitChips),
    'spec_options': jsonEncode(tidyChips(specs)),
  };
}
