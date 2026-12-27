import '../models/entry_enums.dart';
import '../models/material_log.dart';
import '../models/payee.dart';
import '../utils/names.dart';
import 'overview_repository.dart';

/// Worker-days of one trade over a range.
class LabourTotal {
  const LabourTotal(this.tradeName, this.workerDays);

  final String tradeName;
  final int workerDays;
}

/// Money paid to one payee over a range.
class PayeeTotal {
  const PayeeTotal(this.name, this.amountPaise);

  final String name;
  final int amountPaise;
}

/// The Overview's totals for a range (SPEC Screens 9).
class OverviewTotals {
  const OverviewTotals({
    required this.materials,
    required this.labour,
    required this.billCount,
    required this.billsPaise,
    required this.billsWithoutAmount,
    required this.payees,
    required this.paymentsPaise,
  });

  /// Per material, type and unit; received is never netted against used.
  final List<MaterialTotal> materials;
  final List<LabourTotal> labour;
  final int billCount;

  /// The sum of the bills that have an amount.
  final int billsPaise;
  final int billsWithoutAmount;

  /// Largest first.
  final List<PayeeTotal> payees;
  final int paymentsPaise;

  bool get isEmpty => materials.isEmpty && labour.isEmpty && billCount == 0 && payees.isEmpty;
}

/// Adds up [days]. Materials follow [materialOrder] (material ids), then
/// received, used, returned, then the order units first appear; labour
/// follows [tradeOrder] (trade ids). Ids missing from an order go last.
/// Typed payee names merge ignoring case and spaces.
OverviewTotals overviewTotals(
  List<OverviewDay> days, {
  required List<String> materialOrder,
  required List<String> tradeOrder,
}) {
  final siteDays = [for (final day in days) ...day.sites];

  final materialGroups = <(String, MaterialLogType, String), List<MaterialLogEntry>>{};
  for (final entry in siteDays.expand((s) => s.materials)) {
    final log = entry.log;
    materialGroups.putIfAbsent((log.materialId, log.type, log.unit), () => []).add(entry);
  }
  final materialKeys = materialGroups.keys.indexed.toList()
    ..sort((a, b) {
      final (ai, (aMaterial, aType, _)) = a;
      final (bi, (bMaterial, bType, _)) = b;
      final byMaterial = _rank(materialOrder, aMaterial).compareTo(_rank(materialOrder, bMaterial));
      if (byMaterial != 0) return byMaterial;
      final byType = aType.index.compareTo(bType.index);
      return byType != 0 ? byType : ai.compareTo(bi);
    });
  final materials = [
    for (final (_, key) in materialKeys)
      if (materialGroups[key]! case final group)
        MaterialTotal(
          group.first.materialName,
          group.first.log.type,
          group.first.log.unit,
          group.fold(0.0, (sum, entry) => sum + entry.log.quantity),
        ),
  ];

  final trades = <String, (String, int)>{};
  for (final line in siteDays.expand((s) => s.labour)) {
    final (name, days) = trades[line.tradeId] ?? (line.tradeName, 0);
    trades[line.tradeId] = (name, days + line.count);
  }
  final tradeIds = trades.keys.toList()
    ..sort((a, b) => _rank(tradeOrder, a).compareTo(_rank(tradeOrder, b)));

  final bills = [...siteDays.expand((s) => s.bills)];

  final payees = <Object, PayeeTotal>{};
  for (final entry in siteDays.expand((s) => s.payments)) {
    final payee = entry.payment.payee;
    final key = payee is NamedPayee ? nameKey(payee.name) : payee;
    final sum = payees[key];
    payees[key] = PayeeTotal(sum?.name ?? tidyName(entry.payeeName), (sum?.amountPaise ?? 0) + entry.payment.amountPaise);
  }
  final payeeTotals = payees.values.toList()
    ..sort((a, b) {
      final byAmount = b.amountPaise.compareTo(a.amountPaise);
      return byAmount != 0 ? byAmount : a.name.compareTo(b.name);
    });

  return OverviewTotals(
    materials: materials,
    labour: [for (final id in tradeIds) LabourTotal(trades[id]!.$1, trades[id]!.$2)],
    billCount: bills.length,
    billsPaise: bills.fold(0, (sum, bill) => sum + (bill.amountPaise ?? 0)),
    billsWithoutAmount: bills.where((bill) => bill.amountPaise == null).length,
    payees: payeeTotals,
    paymentsPaise: payeeTotals.fold(0, (sum, payee) => sum + payee.amountPaise),
  );
}

/// [id]'s place in [order]; ids not in it go after every listed one.
int _rank(List<String> order, String id) {
  final index = order.indexOf(id);
  return index < 0 ? order.length : index;
}
