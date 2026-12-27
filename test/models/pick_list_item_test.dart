import 'package:flutter_test/flutter_test.dart';
import 'package:trackit/models/building_material.dart';
import 'package:trackit/models/contractor.dart';
import 'package:trackit/models/pick_list_item.dart';
import 'package:trackit/models/trade.dart';
import 'package:trackit/models/vendor.dart';

void main() {
  group('pickable', () {
    const mason = Trade(id: 'm', name: 'Mason');
    const painter = Trade(id: 'p', name: 'Painter', archived: true);
    const helper = Trade(id: 'h', name: 'Helper');

    test('offers only active items, in order', () {
      expect(pickable([mason, painter, helper]), [mason, helper]);
    });

    test('keeps the archived item a record already points at', () {
      expect(pickable([mason, painter, helper], keepId: 'p'), [mason, painter, helper]);
    });
  });

  test('a material row decodes its chip lists and flags', () {
    final material = BuildingMaterial.fromRow({
      'id': 'c', 'name': 'Cement', 'default_unit': 'bags',
      'unit_options': '["bags","tonne"]', 'spec_options': '["OPC 43"]',
      'is_builtin': 1, 'archived': 0, 'sort_order': 2,
    });
    expect(material.defaultUnit, 'bags');
    expect(material.units, ['bags', 'tonne']);
    expect(material.specs, ['OPC 43']);
    expect(material.isBuiltin, isTrue);
    expect(material.archived, isFalse);
  });

  test('a contractor row reads its optional trade and phone', () {
    final withAll = Contractor.fromRow(
        {'id': 'c', 'name': 'Ramesh', 'trade_id': 't', 'phone': '98220', 'archived': 1});
    expect((withAll.tradeId, withAll.phone, withAll.archived), ('t', '98220', true));
    final bare = Contractor.fromRow({'id': 'c', 'name': 'Ramesh', 'trade_id': null, 'phone': null, 'archived': 0});
    expect((bare.tradeId, bare.phone, bare.archived), (null, null, false));
  });

  test('vendor and trade rows read name, phone and archived', () {
    final vendor = Vendor.fromRow({'id': 'v', 'name': 'Shree', 'phone': null, 'archived': 1});
    expect((vendor.name, vendor.phone, vendor.archived), ('Shree', null, true));
    final trade = Trade.fromRow({'id': 't', 'name': 'Mason', 'archived': 0});
    expect((trade.name, trade.archived), ('Mason', false));
  });
}
