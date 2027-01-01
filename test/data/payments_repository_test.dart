import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/data/database.dart';
import 'package:trackit/data/payments_repository.dart';
import 'package:trackit/models/entry_enums.dart';
import 'package:trackit/models/local_date.dart';
import 'package:trackit/models/payee.dart';

import '../helpers/fake_attachments.dart';
import '../helpers/seed.dart';

void main() {
  setUpAll(sqfliteFfiInit);
  late Database db;
  late PaymentsRepository repository;
  late DateTime now;
  const day = LocalDate(2026, 12, 26);

  PaymentDraft draft(
    Payee payee, {
    int amountPaise = 500000,
    PaymentMode mode = PaymentMode.cash,
    String? notes,
    String siteId = 's',
    LocalDate date = day,
  }) => PaymentDraft(siteId: siteId, date: date, payee: payee, amountPaise: amountPaise, mode: mode, notes: notes);

  Future<Map<String, Object?>> row(String id) async => (await db.query('payments', where: 'id = ?', whereArgs: [id])).single;

  setUp(() async {
    db = await openAppDatabase(databaseFactoryFfi, inMemoryDatabasePath);
    await insertSite(db, 's', 'Kothrud');
    await insertSite(db, 't', 'Baner', sortOrder: 1);
    await insertContractor(db, 'c', 'Ramesh Patil');
    await insertVendor(db, 'v', 'Shree Traders');
    now = DateTime(2026, 12, 26, 10);
    repository = PaymentsRepository(db, clock: () => now);
  });
  tearDown(() => db.close());

  test('UPI duplicates across sites require review, self edits and blank IDs do not', () async {
    PaymentDraft upi(String site, String id) => PaymentDraft(siteId: site, date: day,
        payee: const NamedPayee('Tea stall'), amountPaise: 6000, mode: PaymentMode.upi, upiTransactionId: id);
    final first = await repository.add(upi('s', ' 00123 '));
    await repository.update(first, upi('s', '00123'));
    await expectLater(repository.add(upi('t', '00123')), throwsA(isA<DuplicatePayment>()));
    expect(await db.query('payments'), hasLength(1));
    final second = await repository.save(upi('t', '00123'), reviewed: {first});
    await repository.update(second, upi('t', ' '));
    expect((await row(second))['upi_transaction_id'], isNull);
  });

  test('payments to a contractor, a vendor and a typed name are listed for their day with payee names', () async {
    await repository.add(draft(const ContractorPayee('c'), mode: PaymentMode.upi, notes: ' UTR 4471 '));
    now = now.add(const Duration(minutes: 1));
    await repository.add(draft(const VendorPayee('v'), amountPaise: 125050, mode: PaymentMode.cheque));
    now = now.add(const Duration(minutes: 1));
    await repository.add(draft(const NamedPayee(' Tea  stall '), amountPaise: 6000));
    await repository.add(draft(const NamedPayee('Other day'), date: const LocalDate(2026, 12, 25)));
    await repository.add(draft(const NamedPayee('Other site'), siteId: 't'));

    final entries = await repository.forDay('s', day);
    expect([for (final e in entries) e.payeeName], ['Ramesh Patil', 'Shree Traders', 'Tea stall']);
    expect([for (final e in entries) e.payment.payee], const [
      ContractorPayee('c'),
      VendorPayee('v'),
      NamedPayee('Tea stall'),
    ]);
    expect([for (final e in entries) e.payment.amountPaise], [500000, 125050, 6000]);
    expect([for (final e in entries) e.payment.mode], [PaymentMode.upi, PaymentMode.cheque, PaymentMode.cash]);
    expect(entries.first.payment.notes, 'UTR 4471');
    expect(entries.last.payment.notes, isNull);
  });

  test('exactly the payee column of its type is set, also after the payee changes kind', () async {
    final id = await repository.add(draft(const ContractorPayee('c')));
    expect(await row(id), containsPair('payee_type', 'contractor'));
    expect(await row(id), allOf(containsPair('contractor_id', 'c'), containsPair('vendor_id', null), containsPair('payee_name', null)));

    await repository.update(id, draft(const VendorPayee('v')));
    expect(await row(id), allOf(
      containsPair('payee_type', 'vendor'),
      containsPair('contractor_id', null),
      containsPair('vendor_id', 'v'),
      containsPair('payee_name', null),
    ));

    await repository.update(id, draft(const NamedPayee('JCB operator')));
    expect(await row(id), allOf(
      containsPair('payee_type', 'other'),
      containsPair('contractor_id', null),
      containsPair('vendor_id', null),
      containsPair('payee_name', 'JCB operator'),
    ));
  });

  test('an amount above zero and a non-blank typed name are required', () async {
    expect(() => repository.add(draft(const NamedPayee('Tea stall'), amountPaise: 0)), throwsA(isA<InvalidAmountException>()));
    expect(() => repository.add(draft(const NamedPayee('Tea stall'), amountPaise: -100)), throwsA(isA<InvalidAmountException>()));
    expect(() => repository.add(draft(const NamedPayee('   '))), throwsA(isA<PayeeRequiredException>()));
    final id = await repository.add(draft(const NamedPayee('Tea stall')));
    expect(() => repository.update(id, draft(const NamedPayee('Tea stall'), amountPaise: 0)), throwsA(isA<InvalidAmountException>()));
    expect(await db.query('payments'), hasLength(1));
  });

  test('update moves a payment to another date and site and stamps the edit', () async {
    final id = await repository.add(draft(const NamedPayee('Tea stall')));
    now = DateTime(2026, 12, 27, 8);
    await repository.update(id, draft(const NamedPayee('Tea stall'), siteId: 't', date: const LocalDate(2026, 12, 24), amountPaise: 7000));

    expect(await repository.forDay('s', day), isEmpty);
    final moved = (await repository.forDay('t', const LocalDate(2026, 12, 24))).single.payment;
    expect(moved.amountPaise, 7000);
    expect(await row(id), allOf(
      containsPair('created_at', DateTime(2026, 12, 26, 10).millisecondsSinceEpoch),
      containsPair('updated_at', now.millisecondsSinceEpoch),
    ));
  });

  test('delete removes the payment', () async {
    final id = await repository.add(draft(const NamedPayee('Tea stall')));
    await repository.delete(id, FakeAttachmentRepository(db));
    expect(await repository.forDay('s', day), isEmpty);
  });

  test('typed names of earlier payments on any site, latest first, once each ignoring case and spaces', () async {
    await repository.add(draft(const NamedPayee('Tea stall')));
    now = now.add(const Duration(minutes: 1));
    await repository.add(draft(const NamedPayee('JCB operator'), siteId: 't'));
    now = now.add(const Duration(minutes: 1));
    await repository.add(draft(const NamedPayee('tea  STALL')));
    await repository.add(draft(const ContractorPayee('c')));

    expect(await repository.typedNames(), ['tea STALL', 'JCB operator']);
  });
}
