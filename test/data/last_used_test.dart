import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trackit/data/last_used.dart';
import 'package:trackit/models/entry_enums.dart';

void main() {
  Future<LastUsed> open([Map<String, Object> values = const {}]) async {
    SharedPreferences.setMockInitialValues(values);
    return LastUsed(await SharedPreferences.getInstance());
  }

  test('nothing is remembered on first launch', () async {
    final lastUsed = await open();
    expect(lastUsed.siteId, isNull);
  });

  test('remembers the last site across instances', () async {
    final first = await open();
    await first.setSiteId('site-1');
    final second = LastUsed(await SharedPreferences.getInstance());
    expect(second.siteId, 'site-1');
  });

  test('remembers the last material type and payment mode separately', () async {
    final lastUsed = await open();
    await lastUsed.setMaterialType(MaterialLogType.used);
    await lastUsed.setPaymentMode(PaymentMode.upi);
    expect(lastUsed.materialType, MaterialLogType.used);
    expect(lastUsed.paymentMode, PaymentMode.upi);
  });

  test('ignores a stored value that is no longer a known choice', () async {
    final lastUsed = await open({'last_payment_mode': 'barter'});
    expect(lastUsed.paymentMode, isNull);
  });
}
