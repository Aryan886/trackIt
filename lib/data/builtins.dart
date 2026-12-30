import 'package:sqflite/sqflite.dart';

import '../utils/ids.dart';
import 'materials_repository.dart';

/// A material the app ships with (SPEC "Units by material"). The first of
/// [units] is its default unit.
typedef BuiltinMaterial = ({
  String name,
  List<String> units,
  List<String> specs,
});

/// The nine built-in materials in their starting order.
const builtinMaterials = <BuiltinMaterial>[
  (name: 'Dust', units: ['brass', 'cu ft', 'tonne', 'trip'], specs: []),
  (
    name: 'Coarse Aggregates',
    units: ['brass', 'cu ft', 'tonne', 'trip'],
    specs: ['10 mm', '20 mm', '40 mm'],
  ),
  (
    name: 'Cement',
    units: ['bags', 'tonne'],
    specs: ['OPC 43', 'OPC 53', 'PPC'],
  ),
  (
    name: 'Bricks',
    units: ['nos', 'trip'],
    specs: ['Red', 'Fly ash', 'AAC block'],
  ),
  (
    name: 'Steel',
    units: ['kg', 'tonne', 'nos'],
    specs: ['8 mm', '10 mm', '12 mm', '16 mm', '20 mm'],
  ),
  (name: 'Door', units: ['nos'], specs: ['7 ft x 3 ft']),
  (
    name: 'Ply / Laminate Sheet',
    units: ['sheets', 'sq ft'],
    specs: ['6 mm', '12 mm', '18 mm', '8 x 4 ft'],
  ),
  (name: 'Lipping Patti', units: ['running ft', 'nos'], specs: []),
  (name: 'Plumbing Items', units: ['nos', 'm', 'ft'], specs: []),
];

/// The seven built-in trades in their starting order (SPEC "Default trades").
const builtinTrades = [
  'Mason',
  'Helper',
  'Carpenter',
  'Plumber',
  'Electrician',
  'Painter',
  'Bar bender',
];

/// Adds the built-in materials and trades to [batch]. Runs only when the
/// schema is created, so a deleted built-in does not come back.
void seedBuiltins(Batch batch) {
  seedWorkCategories(batch);
  for (final (index, material) in builtinMaterials.indexed) {
    batch.insert('materials', {
      'id': newId(),
      'name': material.name,
      ...materialChipColumns(
        material.units.first,
        material.units,
        material.specs,
      ),
      'is_builtin': 1,
      'sort_order': index,
    });
  }
  for (final (index, name) in builtinTrades.indexed) {
    batch.insert('trades', {
      'id': newId(),
      'name': name,
      'is_builtin': 1,
      'sort_order': index,
    });
  }
}

const builtinWorkCategories = [
  'RCC',
  'Tiling',
  'Electrical',
  'Plumbing',
  'Masonry',
  'Painting',
  'Carpentry',
];

void seedWorkCategories(Batch batch) {
  for (final (index, name) in builtinWorkCategories.indexed) {
    batch.insert('work_categories', {
      'id': newId(),
      'name': name,
      'is_builtin': 1,
      'sort_order': index,
    });
  }
}
