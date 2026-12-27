import 'package:flutter_test/flutter_test.dart';
import 'package:trackit/models/quotation.dart';

void main() {
  test('amount is quantity times rate, in whole paise', () {
    expect(quotationAmountPaise(200, 38000), 7600000); // 200 bags x Rs 380 = Rs 76,000
    expect(quotationAmountPaise(2.5, 450050), 1125125); // 2.5 brass x Rs 4,500.50 = Rs 11,251.25
  });

  test('a fraction of a paisa rounds to the nearest paisa', () {
    expect(quotationAmountPaise(1.5, 3), 5); // 4.5 paise
    expect(quotationAmountPaise(0.333, 100), 33); // 33.3 paise
  });

  test('a pending quotation has no amount', () {
    expect(quotationAmountPaise(200, null), isNull);
  });
}
