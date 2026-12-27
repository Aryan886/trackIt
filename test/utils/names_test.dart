import 'package:flutter_test/flutter_test.dart';
import 'package:trackit/utils/names.dart';

void main() {
  test('names differing only in case and spaces share a key', () {
    expect(nameKey('Shivaji Nagar'), nameKey('shivaji  nagar'));
    expect(nameKey('  Kothrud '), nameKey('KOTHRUD'));
    expect(nameKey('Shivaji\tNagar'), nameKey('shivaji nagar'));
  });

  test('different words have different keys', () {
    expect(nameKey('Shivaji Nagar'), isNot(nameKey('Shivajinagar')));
    expect(nameKey('Site 1'), isNot(nameKey('Site 2')));
  });

  test('tidyName trims and collapses inner spaces but keeps case', () {
    expect(tidyName('  Shivaji   Nagar '), 'Shivaji Nagar');
  });
}
