import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/data/database.dart';
import 'package:trackit/data/material_logs_repository.dart';
import 'package:trackit/data/quotations_repository.dart';
import 'package:trackit/models/attachment.dart';
import 'package:trackit/models/quotation.dart';
import 'package:trackit/models/local_date.dart';

import '../helpers/fake_attachments.dart';

import '../helpers/manage_helpers.dart';
import '../helpers/seed.dart';

void main() {
  setUpAll(sqfliteFfiInit);
  late Database db;
  late QuotationsRepository repository;
  late String cement;
  late DateTime now;
  const day = LocalDate(2026, 12, 26);

  QuotationDraft draft({
    double quantity = 200,
    String unit = 'bags',
    String? vendorId = 'v',
    int? ratePaise = 38000,
    bool gstIncluded = false,
    String? spec,
    String? remarks,
    String siteId = 's',
    LocalDate date = day,
  }) => QuotationDraft(
    siteId: siteId,
    date: date,
    materialId: cement,
    quantity: quantity,
    unit: unit,
    spec: spec,
    vendorId: vendorId,
    ratePaise: ratePaise,
    gstIncluded: gstIncluded,
    remarks: remarks,
  );

  setUp(() async {
    db = await openAppDatabase(databaseFactoryFfi, inMemoryDatabasePath);
    await insertSite(db, 's', 'Kothrud');
    await insertSite(db, 't', 'Baner', sortOrder: 1);
    await insertVendor(db, 'v', 'Shree Traders');
    await insertVendor(db, 'w', 'Om Cement');
    now = DateTime(2026, 12, 26, 10);
    repository = QuotationsRepository(db, clock: () => now);
    cement = await idByName(db, 'materials', 'Cement');
  });
  tearDown(() => db.close());

  test(
    'labour day rates and lump sums resolve category, contractor and pages',
    () async {
      await insertContractor(db, 'c', 'Ravi');
      final category = (await db.query('work_categories', limit: 1)).single;
      final attachments = FakeAttachmentRepository(db);
      QuotationDraft labour(PricingMethod method) => QuotationDraft(
        siteId: 's',
        date: day,
        contractorId: 'c',
        workCategoryId: category['id'] as String,
        pricingMethod: method,
        quantity: 2,
        ratePaise: 500,
      );
      final id = await repository.add(
        labour(PricingMethod.day),
        attachments: attachments,
        pages: ['photo'],
      );
      final entry = (await repository.forDay('s', day)).single;
      expect(entry.categoryName, category['name']);
      expect(entry.partyName, 'Ravi');
      expect(entry.quotation.amountPaise, 1000);
      expect(entry.quotation.unit, 'day');
      final page = (await attachments.list(
        AttachmentOwner.quotation,
        id,
      )).single;
      await repository.update(
        id,
        labour(PricingMethod.lumpSum),
        attachments: attachments,
        removed: {page.id},
      );
      final edited = (await repository.forDay('s', day)).single.quotation;
      expect(edited.amountPaise, 500);
      expect(edited.quantity, isNull);
      expect(await attachments.list(AttachmentOwner.quotation, id), isEmpty);
    },
  );

  test(
    'an incomplete pending quotation needs an edit before filling a rate',
    () async {
      final id = await repository.add(
        QuotationDraft(
          siteId: 's',
          date: day,
          materialId: cement,
          pricingMethod: null,
        ),
      );
      await repository.fillRate(
        id,
        vendorId: 'v',
        ratePaise: 200,
        gstIncluded: false,
      );
      expect(
        (await repository.pending())
            .single
            .entries
            .single
            .quotation
            .pricingMethod,
        isNull,
      );
    },
  );

  test('a quoted quotation is listed for its day with names, amount and when the rate was filled', () async {
    await repository.add(
      draft(spec: ' OPC 53 ', remarks: 'Transport extra', gstIncluded: true),
    );

    final entry = (await repository.forDay('s', day)).single;
    expect(entry.materialName, 'Cement');
    expect(entry.vendorName, 'Shree Traders');
    final quotation = entry.quotation;
    expect(quotation.isPending, isFalse);
    expect(quotation.amountPaise, 7600000);
    expect(quotation.gstIncluded, isTrue);
    expect(quotation.rateFilledAt, now);
    expect(quotation.spec, 'OPC 53');
    expect(quotation.remarks, 'Transport extra');
  });

  test(
    'a skipped quotation is pending, with no GST flag or filled time',
    () async {
      await repository.add(
        draft(ratePaise: null, vendorId: null, gstIncluded: true),
      );

      final quotation = (await repository.forDay('s', day)).single.quotation;
      expect(quotation.isPending, isTrue);
      expect(quotation.amountPaise, isNull);
      expect(quotation.gstIncluded, isNull);
      expect(quotation.rateFilledAt, isNull);
      expect(quotation.vendorId, isNull);
    },
  );

  test(
    'a rate needs a vendor, a rate above zero and a quantity above zero',
    () async {
      expect(
        () => repository.add(draft(vendorId: null)),
        throwsA(isA<VendorRequiredException>()),
      );
      expect(
        () => repository.add(draft(ratePaise: 0)),
        throwsA(isA<InvalidRateException>()),
      );
      expect(
        () => repository.add(draft(quantity: 0)),
        throwsA(isA<InvalidQuantityException>()),
      );
      expect(await repository.forDay('s', day), isEmpty);
    },
  );

  test(
    'filling a rate later keeps the log date and records when it was filled',
    () async {
      final id = await repository.add(draft(ratePaise: null, vendorId: null));
      now = DateTime(2026, 12, 29, 15);

      await repository.fillRate(
        id,
        vendorId: 'w',
        ratePaise: 36500,
        gstIncluded: true,
      );

      final entry = (await repository.forDay('s', day)).single;
      expect(entry.vendorName, 'Om Cement');
      expect(entry.quotation.ratePaise, 36500);
      expect(entry.quotation.gstIncluded, isTrue);
      expect(entry.quotation.rateFilledAt, DateTime(2026, 12, 29, 15));
    },
  );

  test(
    'filling a rate leaves a quotation that already has one alone',
    () async {
      final id = await repository.add(draft());
      now = DateTime(2026, 12, 29, 15);
      await repository.fillRate(
        id,
        vendorId: 'w',
        ratePaise: 1,
        gstIncluded: true,
      );
      final quotation = (await repository.forDay('s', day)).single.quotation;
      expect(quotation.ratePaise, 38000);
      expect(quotation.vendorId, 'v');
      expect(quotation.rateFilledAt, DateTime(2026, 12, 26, 10));
    },
  );

  test('filling a rate checks the vendor and the rate', () async {
    final id = await repository.add(draft(ratePaise: null, vendorId: null));
    expect(
      () => repository.fillRate(
        id,
        vendorId: null,
        ratePaise: 100,
        gstIncluded: false,
      ),
      throwsA(isA<VendorRequiredException>()),
    );
    expect(
      () => repository.fillRate(
        id,
        vendorId: 'v',
        ratePaise: 0,
        gstIncluded: false,
      ),
      throwsA(isA<InvalidRateException>()),
    );
  });

  test(
    'an edit sets the filled time only when the rate goes from empty to filled',
    () async {
      final id = await repository.add(draft(ratePaise: null, vendorId: null));

      now = DateTime(2026, 12, 27, 9);
      await repository.update(id, draft(ratePaise: 40000));
      expect(
        (await repository.forDay('s', day)).single.quotation.rateFilledAt,
        DateTime(2026, 12, 27, 9),
      );

      now = DateTime(2026, 12, 28, 9);
      await repository.update(id, draft(ratePaise: 39000, gstIncluded: true));
      var quotation = (await repository.forDay('s', day)).single.quotation;
      expect(quotation.ratePaise, 39000);
      expect(quotation.rateFilledAt, DateTime(2026, 12, 27, 9));

      await repository.update(id, draft(ratePaise: null));
      quotation = (await repository.forDay('s', day)).single.quotation;
      expect(quotation.isPending, isTrue);
      expect(quotation.gstIncluded, isNull);
      expect(quotation.rateFilledAt, isNull);
    },
  );

  test('an edit can move a quotation to another date and site', () async {
    final id = await repository.add(draft());
    await repository.update(
      id,
      draft(siteId: 't', date: const LocalDate(2026, 12, 20)),
    );
    expect(await repository.forDay('s', day), isEmpty);
    expect(
      await repository.forDay('t', const LocalDate(2026, 12, 20)),
      hasLength(1),
    );
  });

  test('delete removes the quotation', () async {
    final id = await repository.add(draft());
    await repository.delete(id);
    expect(await repository.forDay('s', day), isEmpty);
  });

  test('pending lists every rate-less quotation by site, oldest site and oldest row first', () async {
    await insertSite(db, 'x', 'Wakad', sortOrder: 2, archived: true);
    Future<String> pending(String siteId, LocalDate date, {String? remarks}) =>
        repository.add(
          draft(
            siteId: siteId,
            date: date,
            ratePaise: null,
            vendorId: null,
            remarks: remarks,
          ),
        );

    await pending(
      's',
      const LocalDate(2026, 12, 24),
      remarks: 'later the same day',
    );
    final kothrudFirst = await pending('s', const LocalDate(2026, 12, 22));
    await pending('t', const LocalDate(2026, 12, 25));
    final baner = await pending('t', const LocalDate(2026, 12, 20));
    final wakad = await pending('x', const LocalDate(2026, 12, 21));
    await repository.add(
      draft(date: const LocalDate(2026, 12, 1)),
    ); // quoted: not pending
    final kothrudSameDay = await pending(
      's',
      const LocalDate(2026, 12, 22),
      remarks: 'saved second',
    );

    final groups = await repository.pending();
    expect([for (final g in groups) g.siteName], ['Baner', 'Wakad', 'Kothrud']);
    expect([for (final g in groups) g.archived], [false, true, false]);
    expect(groups.first.entries.first.quotation.id, baner);
    expect(groups[1].entries.single.quotation.id, wakad);
    expect([for (final e in groups.last.entries) e.quotation.id].take(2), [
      kothrudFirst,
      kothrudSameDay,
    ]);
    expect(groups.last.entries.last.quotation.remarks, 'later the same day');
    expect(groups.fold(0, (n, g) => n + g.entries.length), 6);
  });

  test('a filled quotation leaves the pending list', () async {
    final id = await repository.add(draft(ratePaise: null, vendorId: null));
    await repository.fillRate(
      id,
      vendorId: 'v',
      ratePaise: 100,
      gstIncluded: false,
    );
    expect(await repository.pending(), isEmpty);
  });

  test("saving a quotation leaves the material's default unit alone", () async {
    await repository.add(draft(unit: 'tonne'));
    final row = (await db.query(
      'materials',
      where: 'id = ?',
      whereArgs: [cement],
    )).single;
    expect(row['default_unit'], 'bags');
  });
}
