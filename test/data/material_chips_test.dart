import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:trackit/data/materials_repository.dart';

void main() {
  test('tidies the chips and stores the default as its chip is spelled', () {
    final columns = materialChipColumns(' BAGS', ['bags', ' tonne ', 'Bags'], ['OPC  43', '', 'opc 43']);
    expect(columns['default_unit'], 'bags');
    expect(jsonDecode(columns['unit_options']! as String), ['bags', 'tonne']);
    expect(jsonDecode(columns['spec_options']! as String), ['OPC 43']);
  });

  test('a material with no units is rejected', () {
    expect(() => materialChipColumns('', [' ', ''], const []), throwsA(isA<NoUnitsException>()));
  });

  test('the default unit must be one of the unit chips', () {
    expect(() => materialChipColumns('litre', ['can'], const []), throwsArgumentError);
  });
}
