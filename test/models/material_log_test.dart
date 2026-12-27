import 'package:flutter_test/flutter_test.dart';
import 'package:trackit/models/entry_enums.dart';
import 'package:trackit/models/local_date.dart';
import 'package:trackit/models/material_log.dart';

MaterialLogEntry entry(String material, MaterialLogType type, double quantity, String unit) {
  return MaterialLogEntry(
    log: MaterialLog(
      id: '$material-$type-$quantity-$unit',
      siteId: 's',
      date: const LocalDate(2026, 12, 26),
      type: type,
      materialId: material,
      quantity: quantity,
      unit: unit,
    ),
    materialName: material,
  );
}

void main() {
  const received = MaterialLogType.received;
  const used = MaterialLogType.used;

  group('materialTotals', () {
    test('keeps single-entry groups and counts the entries in each', () {
      final totals = materialTotals([
        entry('Cement', received, 50, 'bags'),
        entry('Cement', used, 30, 'bags'),
        entry('Cement', received, 20, 'bags'),
      ]);
      expect([for (final t in totals) (t.materialId, t.type, t.quantity, t.entryCount)], [
        ('Cement', received, 70.0, 2),
        ('Cement', used, 30.0, 1),
      ]);
    });

    test('no entries give no totals', () {
      expect(materialTotals(const []), isEmpty);
    });
  });

  group('dayMaterialTotals', () {
    test('adds like material, type and unit, in order of first entry', () {
      final totals = dayMaterialTotals([
        entry('Cement', received, 50, 'bags'),
        entry('Dust', used, 2, 'brass'),
        entry('Cement', received, 30, 'bags'),
      ]);
      expect(totals.map((t) => (t.materialName, t.type, t.quantity, t.unit)), [
        ('Cement', received, 80.0, 'bags'),
        ('Dust', used, 2.0, 'brass'),
      ]);
    });

    test('never nets received against used, and keeps unlike units apart', () {
      final totals = dayMaterialTotals([
        entry('Dust', received, 12, 'brass'),
        entry('Dust', received, 300, 'cu ft'),
        entry('Dust', used, 2, 'brass'),
        entry('Dust', received, 1, 'brass'),
      ]);
      expect(totals.map((t) => (t.type, t.quantity, t.unit)), [
        (received, 13.0, 'brass'),
        (received, 300.0, 'cu ft'),
        (used, 2.0, 'brass'),
      ]);
    });

    test('is empty when every group has a single entry, so it adds nothing to the rows', () {
      expect(dayMaterialTotals([entry('Cement', received, 50, 'bags'), entry('Cement', used, 5, 'bags')]), isEmpty);
    });
  });
}
