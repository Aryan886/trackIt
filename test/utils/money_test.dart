import 'package:flutter_test/flutter_test.dart';
import 'package:trackit/utils/money.dart';

void main() {
  group('parsePaise', () {
    test('typed rupees become whole paise', () {
      expect(parsePaise('1250.50'), 125050);
      expect(parsePaise('1,25,000'), 12500000);
      expect(parsePaise('0.5'), 50);
    });

    test('rejects text that is not an amount', () {
      expect(parsePaise(''), isNull);
      expect(parsePaise('12.345'), isNull);
      expect(parsePaise('-5'), isNull);
      expect(parsePaise('abc'), isNull);
      expect(parsePaise('99999999999999999999'), isNull);
    });
  });

  group('formatPaise', () {
    test('uses Indian digit grouping and the rupee sign', () {
      expect(formatPaise(12500050), '₹1,25,000.50');
      expect(formatPaise(0), '₹0.00');
    });

    test('keeps the sign on both rupees and paise of a negative amount', () {
      expect(formatPaise(-230), '-₹2.30');
      expect(formatPaise(-50), '-₹0.50');
    });
  });

  group('editablePaise', () {
    test('gives every paisa back with no grouping, so an untouched field saves the same rate', () {
      expect(editablePaise(38000), '380');
      expect(editablePaise(125050), '1250.50');
      expect(editablePaise(5), '0.05');
      for (final paise in [38000, 125050, 5]) {
        expect(parsePaise(editablePaise(paise)), paise);
      }
    });
  });
}
