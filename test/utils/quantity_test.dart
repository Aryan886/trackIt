import 'package:flutter_test/flutter_test.dart';
import 'package:trackit/utils/quantity.dart';

void main() {
  group('parseQuantity', () {
    test('reads whole numbers, decimals and grouped digits', () {
      expect(parseQuantity('50'), 50);
      expect(parseQuantity(' 2.5 '), 2.5);
      expect(parseQuantity('.5'), 0.5);
      expect(parseQuantity('1,200'), 1200);
    });

    test('rejects zero, negatives, blanks and junk', () {
      for (final text in ['', '  ', '0', '0.0', '-3', '2.5.1', 'abc', '1e3', 'NaN', 'Infinity']) {
        expect(parseQuantity(text), isNull, reason: text);
      }
    });
  });

  group('formatQuantity', () {
    test('drops a trailing .0 and keeps up to three decimals', () {
      expect(formatQuantity(50), '50');
      expect(formatQuantity(2.5), '2.5');
      expect(formatQuantity(0.1 + 0.2), '0.3');
      expect(formatQuantity(1.2346), '1.235');
    });

    test('groups digits the Indian way', () {
      expect(formatQuantity(125000), '1,25,000');
    });
  });

  group('editableQuantity', () {
    test('keeps every stored decimal, with no grouping, so an edit never rounds', () {
      expect(editableQuantity(50), '50');
      expect(editableQuantity(1200), '1200');
      expect(editableQuantity(2.3456), '2.3456');
      expect(parseQuantity(editableQuantity(2.3456)), 2.3456);
    });
  });
}
