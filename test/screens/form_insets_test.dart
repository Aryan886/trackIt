import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackit/models/entry_kind.dart';
import 'package:trackit/screens/add_grid.dart';
import 'package:trackit/screens/day_page.dart';
import 'package:trackit/screens/material_entry_form.dart';
import 'package:trackit/screens/payment_form.dart';
import 'package:trackit/widgets/entry_view_sheet.dart';

import '../helpers/app_harness.dart';
import '../helpers/manage_helpers.dart';

const navBar = 48.0;

/// A phone drawn edge to edge, its navigation bar over the bottom 48 px.
void edgeToEdgePhone(WidgetTester tester) {
  phoneScreen(tester);
  tester.view.padding = const FakeViewPadding(bottom: navBar);
  tester.view.viewPadding = const FakeViewPadding(bottom: navBar);
}

/// Scrolls every scrollable on screen to its end, then checks [button]
/// sits wholly above the navigation bar.
Future<void> expectClearOfNavBar(WidgetTester tester, Finder button) async {
  for (final scrollable in tester.stateList<ScrollableState>(find.byType(Scrollable))) {
    scrollable.position.jumpTo(scrollable.position.maxScrollExtent);
  }
  await tester.pumpAndSettle();
  final screen = tester.view.physicalSize.height / tester.view.devicePixelRatio;
  expect(tester.getRect(button).bottom, lessThanOrEqualTo(screen - navBar));
}

Future<void> openAdd(WidgetTester tester, String label) async {
  await tapVisible(tester, find.byKey(DayPage.addButtonKey));
  await tapVisible(tester, find.descendant(of: find.byType(AddGrid), matching: find.text(label)));
}

void main() {
  setUpAll(sqfliteFfiInit);

  Future<void> oneSite(Database db) => insertSite(db, 's', 'Kothrud');

  testWidgets('the add material sheet scrolls its buttons clear of the navigation bar', (tester) async {
    edgeToEdgePhone(tester);
    final app = await pumpApp(tester, seed: oneSite);
    await openAdd(tester, app.l10n.addMaterial);
    await tapVisible(tester, find.text('Cement'));
    await expectClearOfNavBar(tester, find.byKey(MaterialEntryForm.saveAnotherKey));
  });

  testWidgets('the add payment sheet scrolls Save clear of the navigation bar', (tester) async {
    edgeToEdgePhone(tester);
    final app = await pumpApp(tester, seed: oneSite);
    await openAdd(tester, app.l10n.addPayment);
    await expectClearOfNavBar(tester, find.byKey(PaymentForm.saveKey));
  });

  testWidgets('the view sheet and the edit screen keep their buttons clear of the navigation bar', (tester) async {
    edgeToEdgePhone(tester);
    final app = await pumpApp(tester, openSections: const [EntryKind.payments], seed: (db) async {
      await oneSite(db);
      await insertPayment(db, 'p', siteId: 's');
    });
    await tapVisible(tester, find.text(app.l10n.paymentRowTitle('Tea stall', '₹1.00')));
    await expectClearOfNavBar(tester, find.byKey(EntryViewSheet.editKey));
    await tapVisible(tester, find.byKey(EntryViewSheet.editKey));
    await expectClearOfNavBar(tester, find.byKey(PaymentForm.saveKey));
  });

  testWidgets('Manage forms keep Save clear of the navigation bar', (tester) async {
    edgeToEdgePhone(tester);
    final app = await openManageList(tester, (app) => app.l10n.manageTrades, seed: oneSite);
    await tapVisible(tester, find.byType(FloatingActionButton));
    await expectClearOfNavBar(tester, find.text(app.l10n.save));
  });
}
