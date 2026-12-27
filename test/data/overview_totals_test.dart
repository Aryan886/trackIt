import 'package:flutter_test/flutter_test.dart';
import 'package:trackit/data/bills_repository.dart';
import 'package:trackit/data/labour_repository.dart';
import 'package:trackit/data/overview_repository.dart';
import 'package:trackit/data/overview_totals.dart';
import 'package:trackit/models/entry_enums.dart';
import 'package:trackit/models/local_date.dart';
import 'package:trackit/models/material_log.dart';
import 'package:trackit/models/payee.dart';
import 'package:trackit/models/payment.dart';
import 'package:trackit/models/site.dart';

const day1 = LocalDate(2026, 12, 20);
const day2 = LocalDate(2026, 12, 21);

OverviewSiteDay siteDay(LocalDate date, {String siteId = 'k'}) =>
    OverviewSiteDay(Site(id: siteId, name: siteId), date);

MaterialLogEntry material(String id, String materialId, MaterialLogType type, double quantity, String unit) =>
    MaterialLogEntry(
      log: MaterialLog(
        id: id, siteId: 'k', date: day1, type: type, materialId: materialId, quantity: quantity, unit: unit,
      ),
      materialName: materialId == 'cement' ? 'Cement' : 'Dust',
    );

LabourLine labour(String tradeId, int count) =>
    LabourLine(siteId: 'k', date: day1, tradeId: tradeId, tradeName: tradeId == 'mason' ? 'Mason' : 'Helper', count: count);

Bill bill(String id, int? amountPaise) => Bill.fromRow({
  'id': id, 'site_id': 'k', 'log_date': '$day1', 'amount_paise': amountPaise, 'source': 'gallery', 'page_count': 1,
});

PaymentEntry payment(String id, Payee payee, String name, int amountPaise) => PaymentEntry(
  payment: Payment(id: id, siteId: 'k', date: day1, payee: payee, amountPaise: amountPaise, mode: PaymentMode.cash),
  payeeName: name,
);

void main() {
  const order = (materials: ['cement', 'dust'], trades: ['mason', 'helper']);

  OverviewTotals totalsOf(List<OverviewSiteDay> siteDays) => overviewTotals(
    [for (final s in siteDays) OverviewDay(s.date, [s])],
    materialOrder: order.materials,
    tradeOrder: order.trades,
  );

  test('materials add only like material, type and unit, in material order', () {
    final first = siteDay(day1)
      ..materials.addAll([
        material('a', 'dust', MaterialLogType.received, 12, 'brass'),
        material('b', 'dust', MaterialLogType.received, 300, 'cu ft'),
        material('c', 'dust', MaterialLogType.used, 5, 'brass'),
      ]);
    final second = siteDay(day2, siteId: 'b')
      ..materials.addAll([
        material('d', 'dust', MaterialLogType.received, 3, 'brass'),
        material('e', 'cement', MaterialLogType.received, 50, 'bags'),
      ]);

    final lines = [
      for (final t in totalsOf([first, second]).materials) (t.materialName, t.type, t.quantity, t.unit),
    ];

    expect(lines, [
      ('Cement', MaterialLogType.received, 50.0, 'bags'),
      ('Dust', MaterialLogType.received, 15.0, 'brass'),
      ('Dust', MaterialLogType.received, 300.0, 'cu ft'),
      ('Dust', MaterialLogType.used, 5.0, 'brass'),
    ]);
  });

  test('received, used and returned stay separate lines in that order', () {
    final day = siteDay(day1)
      ..materials.addAll([
        material('r', 'cement', MaterialLogType.returned, 2, 'bags'),
        material('u', 'cement', MaterialLogType.used, 30, 'bags'),
        material('v', 'cement', MaterialLogType.received, 50, 'bags'),
      ]);

    expect([for (final t in totalsOf([day]).materials) (t.type, t.quantity)], [
      (MaterialLogType.received, 50.0),
      (MaterialLogType.used, 30.0),
      (MaterialLogType.returned, 2.0),
    ]);
  });

  test('labour adds worker-days per trade across dates and sites, in trade order', () {
    final first = siteDay(day1)..labour.addAll([labour('helper', 6), labour('mason', 4)]);
    final second = siteDay(day2, siteId: 'b')..labour.add(labour('mason', 3));

    expect([for (final t in totalsOf([first, second]).labour) (t.tradeName, t.workerDays)], [('Mason', 7), ('Helper', 6)]);
  });

  test('bill amounts add in paise and bills with no amount are counted', () {
    final day = siteDay(day1)..bills.addAll([bill('a', 500000), bill('b', 125050), bill('c', null)]);

    final totals = totalsOf([day]);

    expect((totals.billsPaise, totals.billCount, totals.billsWithoutAmount), (625050, 3, 1));
  });

  test('payments total per payee, largest first, with typed names merged ignoring case and spaces', () {
    final first = siteDay(day1)
      ..payments.addAll([
        payment('1', const ContractorPayee('c'), 'Ramesh Patil', 250000),
        payment('2', const NamedPayee('Tea stall'), 'Tea stall', 6000),
        payment('3', const VendorPayee('v'), 'Shree Traders', 125050),
      ]);
    final second = siteDay(day2, siteId: 'b')
      ..payments.addAll([
        payment('4', const ContractorPayee('c'), 'Ramesh Patil', 250000),
        payment('5', const NamedPayee('tea  stall'), 'tea  stall', 4000),
      ]);

    final totals = totalsOf([first, second]);

    expect([for (final p in totals.payees) (p.name, p.amountPaise)], [
      ('Ramesh Patil', 500000),
      ('Shree Traders', 125050),
      ('Tea stall', 10000),
    ]);
    expect(totals.paymentsPaise, 635050);
  });

  test('a contractor and a vendor with the same name stay apart; equal totals sort by name', () {
    final day = siteDay(day1)
      ..payments.addAll([
        payment('1', const VendorPayee('v'), 'Patil', 1000),
        payment('2', const ContractorPayee('c'), 'Patil', 1000),
        payment('3', const NamedPayee('Auto'), 'Auto', 1000),
      ]);

    expect([for (final p in totalsOf([day]).payees) p.name], ['Auto', 'Patil', 'Patil']);
  });

  test('no entries give empty totals', () {
    final totals = totalsOf([]);
    expect(totals.isEmpty, isTrue);
    expect((totals.billCount, totals.paymentsPaise), (0, 0));
  });

  test('the summary gives one figure per kind: distinct materials, worker-days, billed and paid', () {
    final first = siteDay(day1)
      ..materials.addAll([
        material('a', 'dust', MaterialLogType.received, 12, 'brass'),
        material('b', 'dust', MaterialLogType.used, 5, 'brass'),
        material('c', 'cement', MaterialLogType.received, 50, 'bags'),
      ])
      ..labour.addAll([labour('mason', 2), labour('helper', 3)])
      ..bills.addAll([bill('x', 1000000), bill('y', null)])
      ..payments.add(payment('p', const NamedPayee('Ramesh'), 'Ramesh', 500000));
    final second = siteDay(day2)..labour.add(labour('mason', 4));

    final summary = totalsOf([first, second]).summary;

    expect(summary.materialCount, 2);
    expect(summary.workerDays, 9);
    expect(summary.billedPaise, 1000000);
    expect(summary.paidPaise, 500000);
  });
}
