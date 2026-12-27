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

  int get paymentsPaise => payees.fold(0, (sum, payee) => sum + payee.amountPaise);

  bool get isEmpty => materials.isEmpty && labour.isEmpty && billCount == 0 && payees.isEmpty;

  /// One figure per kind, for the collapsed Totals line.
  TotalsSummary get summary => (
    materialCount: {for (final total in materials) total.materialId}.length,
    workerDays: labour.fold(0, (sum, total) => sum + total.workerDays),
    billedPaise: billsPaise,
    paidPaise: paymentsPaise,
  );
}

/// The collapsed Totals line: distinct materials, all worker-days, the
/// billed sum and the paid sum.
typedef TotalsSummary = ({int materialCount, int workerDays, int billedPaise, int paidPaise});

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
  final materialRank = _ranks(materialOrder);
  final tradeRank = _ranks(tradeOrder);

  final materials = materialTotals(siteDays.expand((s) => s.materials)).indexed.toList()
    ..sort((a, b) {
      final (ai, at) = a;
      final (bi, bt) = b;
      final byMaterial = materialRank(at.materialId).compareTo(materialRank(bt.materialId));
      if (byMaterial != 0) return byMaterial;
      final byType = at.type.index.compareTo(bt.type.index);
      // Index last keeps units in the order they first appear.
      return byType != 0 ? byType : ai.compareTo(bi);
    });

  final trades = <String, LabourTotal>{};
  for (final line in siteDays.expand((s) => s.labour)) {
    final sum = trades[line.tradeId];
    trades[line.tradeId] = LabourTotal(line.tradeName, (sum?.workerDays ?? 0) + line.count);
  }
  final tradeIds = trades.keys.toList()..sort((a, b) => tradeRank(a).compareTo(tradeRank(b)));

  final bills = [...siteDays.expand((s) => s.bills)];

  final payees = <Object, PayeeTotal>{};
  for (final entry in siteDays.expand((s) => s.payments)) {
    final payee = entry.payment.payee;
    final key = payee is NamedPayee ? nameKey(payee.name) : payee;
    final sum = payees[key];
    payees[key] = PayeeTotal(sum?.name ?? tidyName(entry.payeeName), (sum?.amountPaise ?? 0) + entry.payment.amountPaise);
  }

  return OverviewTotals(
    materials: [for (final (_, total) in materials) total],
    labour: [for (final id in tradeIds) trades[id]!],
    billCount: bills.length,
    billsPaise: bills.fold(0, (sum, bill) => sum + (bill.amountPaise ?? 0)),
    billsWithoutAmount: bills.where((bill) => bill.amountPaise == null).length,
    payees: payees.values.toList()
      ..sort((a, b) {
        final byAmount = b.amountPaise.compareTo(a.amountPaise);
        return byAmount != 0 ? byAmount : a.name.compareTo(b.name);
      }),
  );
}

/// Each id's place in [order]; ids not in it go after every listed one.
int Function(String id) _ranks(List<String> order) {
  final ranks = {for (final (i, id) in order.indexed) id: i};
  return (id) => ranks[id] ?? order.length;
}
