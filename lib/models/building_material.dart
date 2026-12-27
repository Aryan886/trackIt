import 'dart:convert';

import 'pick_list_item.dart';

/// A material the engineer logs: Cement, Dust, ... Named so it does not
/// clash with Flutter's `Material` widget.
class BuildingMaterial implements PickListItem {
  const BuildingMaterial({
    required this.id,
    required this.name,
    required this.defaultUnit,
    required this.units,
    this.specs = const [],
    this.isBuiltin = false,
    this.archived = false,
  });

  factory BuildingMaterial.fromRow(Map<String, Object?> row) => BuildingMaterial(
        id: row['id']! as String,
        name: row['name']! as String,
        defaultUnit: row['default_unit']! as String,
        units: _decodeList(row['unit_options']),
        specs: _decodeList(row['spec_options']),
        isBuiltin: row['is_builtin'] == 1,
        archived: row['archived'] == 1,
      );

  static List<String> _decodeList(Object? json) => (jsonDecode(json! as String) as List).cast<String>();

  @override
  final String id;
  @override
  final String name;

  /// Preselected on a new entry; always one of [units].
  final String defaultUnit;

  /// The unit chips on the entry sheet, [defaultUnit] included.
  final List<String> units;

  /// Quick-pick chips for the optional size / grade field.
  final List<String> specs;

  /// One of the nine materials TrackIt ships with.
  final bool isBuiltin;
  @override
  final bool archived;
}
