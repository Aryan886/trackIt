import 'package:flutter_test/flutter_test.dart';
import 'package:trackit/models/entry_kind.dart';

void main() {
  test('only Work done and Labour are one per date + site', () {
    expect({for (final kind in EntryKind.values) if (kind.onePerDay) kind},
        {EntryKind.workDone, EntryKind.labour});
  });

  test('the add grid lists each kind once, Material first (SPEC Screens 2)', () {
    expect(EntryKind.addGridOrder, [
      EntryKind.materials, EntryKind.labour, EntryKind.workDone,
      EntryKind.quotations, EntryKind.bills, EntryKind.payments,
    ]);
  });

  test('each kind names its entry table', () {
    expect([for (final kind in EntryKind.values) kind.table], [
      'work_notes', 'labour_counts', 'material_logs',
      'quotations', 'contractor_bills', 'payments',
    ]);
  });
}
