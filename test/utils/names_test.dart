import 'package:flutter_test/flutter_test.dart';
import 'package:trackit/utils/names.dart';

void main() {
  test('names differing only in case and spaces are the same', () {
    expect(sameName('Shivaji Nagar', 'shivaji  nagar'), isTrue);
    expect(sameName('  Kothrud ', 'KOTHRUD'), isTrue);
    expect(sameName('Shivaji\tNagar', 'shivaji nagar'), isTrue);
  });

  test('different words are different names', () {
    expect(sameName('Shivaji Nagar', 'Shivajinagar'), isFalse);
    expect(sameName('Site 1', 'Site 2'), isFalse);
  });

  test('tidyName trims and collapses inner spaces but keeps case', () {
    expect(tidyName('  Shivaji   Nagar '), 'Shivaji Nagar');
  });
}
