import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_sharing_intent/model/sharing_file.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/data/bills_repository.dart';
import 'package:trackit/models/entry_enums.dart';
import 'package:trackit/screens/bill_screen.dart';
import 'package:trackit/screens/day_page.dart';
import 'package:trackit/screens/pending_screen.dart';
import 'package:trackit/screens/quotation_form.dart';
import 'package:trackit/widgets/photo_strip.dart';
import 'package:trackit/widgets/pick_list_form.dart';

import 'package:trackit/widgets/entry_view_sheet.dart';

import '../helpers/app_harness.dart';
import '../helpers/manage_helpers.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  final shared = [
    SharedFile(value: 'caption', type: SharedMediaType.TEXT),
    SharedFile(value: 'one.jpg', type: SharedMediaType.IMAGE),
    SharedFile(value: 'two.png', type: SharedMediaType.IMAGE),
  ];

  testWidgets('shared labour quotation saves ordered pages before pricing', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, shares: Stream.value(shared), seed: (db) => insertSite(db, 's', 'Baner'));
    await tapVisible(tester, find.widgetWithText(ListTile, app.l10n.addQuotation));
    await tapText(tester, app.l10n.labourQuotationType);
    await tapText(tester, 'Tiling');
    await tapVisible(tester, find.text(app.l10n.savePendingQuote));
    final row = (await app.db.query('quotations')).single;
    expect(row['work_category_id'], await idByName(app.db, 'work_categories', 'Tiling'));
    expect(row['quantity'], isNull);
    expect(row['pricing_method'], isNull);
    expect(row['rate_paise'], isNull);
    expect(app.attachments.added, ['one.jpg', 'two.png']);
    expect(await app.db.query('contractor_bills'), isEmpty);
  });

  testWidgets('shared material quote gets quantity and vendor later through Pending', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, shares: Stream.value(shared), seed: (db) async {
      await insertSite(db, 's', 'Baner');
      await insertVendor(db, 'vendor', 'Kumar');
    });
    await tapVisible(tester, find.widgetWithText(ListTile, app.l10n.addQuotation));
    await tapVisible(tester, find.text(app.l10n.materialQuotationType));
    await tapVisible(tester, find.text('Cement'));
    await tapVisible(tester, find.text(app.l10n.savePendingQuote));
    final pending = (await app.db.query('quotations')).single;
    expect(pending['quantity'], isNull);
    await tapVisible(tester, navTab(app.l10n.navPending));
    await tapVisible(tester, find.byKey(PendingScreen.rowKey(pending['id'] as String)));
    await tester.enterText(find.byKey(QuotationForm.quantityKey), '8');
    await tapVisible(tester, find.byKey(QuotationForm.vendorChipKey('vendor')));
    await tester.enterText(find.byKey(QuotationForm.rateKey), '375');
    await tapVisible(tester, find.byKey(QuotationForm.saveKey));
    final priced = (await app.db.query('quotations')).single;
    expect(priced['quantity'], 8);
    expect(priced['unit'], 'bags');
    expect(priced['rate_paise'], 37500);
    expect((await app.db.query('attachments')).map((page) => page['owner_id']), [pending['id'], pending['id']]);
  });

  testWidgets('cold share waits for first site and explicit save', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(tester, shares: Stream.value([...shared, shared[1]]));
    expect(find.text(app.l10n.billNeedsSite), findsOneWidget);
    await tester.enterText(find.byKey(PickListForm.nameFieldKey), 'Baner');
    await tapVisible(tester, find.text(app.l10n.save));
    await tapVisible(tester, find.byKey(const ValueKey('share-bill')));
    expect(find.byType(BillScreen), findsOneWidget);
    expect(app.attachments.added, isEmpty);
    // Remove the last A from A, B, A without disturbing the earlier A.
    await tapVisible(tester, find.byTooltip(app.l10n.removePhoto).last);
    await tapVisible(tester, find.text(app.l10n.save));
    expect(app.attachments.added, ['one.jpg', 'two.png']);
    expect(find.text(app.l10n.billPages(2)), findsOneWidget);
  });

  testWidgets('two shares use today and last site, deleting one leaves the other', (tester) async {
    phoneScreen(tester);
    final shares = StreamController<List<SharedFile>>.broadcast();
    addTearDown(shares.close);
    final app = await pumpApp(
      tester,
      shares: shares.stream,
      prefsValues: {'last_site_id': 'b'},
      seed: (db) async {
        await insertSite(db, 'a', 'Baner');
        await insertSite(db, 'b', 'Kothrud');
      },
    );
    shares.add(shared);
    shares.add(shared);
    await tester.pumpAndSettle();
    for (var i = 0; i < 2; i++) {
      await tapVisible(tester, find.byKey(const ValueKey('share-bill')));
      expect(find.text('Kothrud'), findsOneWidget);
      expect(find.text('Sat, 26 Dec 2026'), findsOneWidget);
      await tapVisible(tester, find.text(app.l10n.save));
    }
    final bills = BillsRepository(app.db);
    final entries = await bills.forDay('b', testToday);
    expect(entries.map((bill) => bill.source), [BillSource.share, BillSource.share]);
    await tapVisible(tester, find.byType(PageThumbnail).first);
    await tapVisible(tester, find.byKey(EntryViewSheet.editKey));
    await tapVisible(tester, find.byTooltip(app.l10n.delete));
    await tester.drag(find.byType(SnackBar), const Offset(0, 150));
    await tester.pumpAndSettle();
    expect((await bills.forDay('b', testToday)).single.id, entries.last.id);
    expect(find.byType(PageThumbnail), findsOneWidget);
  });

  testWidgets('camera, gallery and files keep order and block an empty bill', (tester) async {
    phoneScreen(tester);
    final app = await pumpApp(
      tester,
      seed: (db) async {
        await insertSite(db, 'a', 'Baner');
        await insertContractor(db, 'c', 'Patil', tradeId: await idByName(db, 'trades', 'Mason'));
      },
    );
    final labels = app.l10n;
    await tapVisible(tester, find.byKey(DayPage.addButtonKey));
    await tapText(tester, labels.addBill);
    await tapText(tester, labels.photoCamera);
    await tapVisible(tester, find.byTooltip(labels.removePhoto));
    final save = find.widgetWithText(FilledButton, labels.save);
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    for (final picker in [labels.photoGallery, labels.photoFiles]) {
      await tapText(tester, labels.addPhoto);
      await tapText(tester, picker);
    }
    await tapText(tester, labels.supplierNone);
    await tapVisible(tester, find.text('Patil').last);
    expect(find.text('Mason'), findsOneWidget);
    await tapText(tester, 'Mason');
    await tapVisible(tester, find.text('Painter').last);
    await tester.enterText(find.widgetWithText(TextField, labels.billAmount), '175.50');
    await tapVisible(tester, save);
    final bill = (await BillsRepository(app.db).forDay('a', testToday)).single;
    expect(bill.source, BillSource.camera);
    expect(bill.pageCount, 2);
    expect(bill.trade, 'Painter');
    expect(bill.amountPaise, 17550);
    expect(find.byType(PageThumbnail), findsOneWidget);
    await tapVisible(tester, find.text('Patil'));
    await tapVisible(tester, find.byKey(EntryViewSheet.editKey));
    await tapVisible(tester, find.byTooltip(labels.delete));
    await tapText(tester, labels.undo);
    expect(find.text('Patil'), findsOneWidget);
  });
}
