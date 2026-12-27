import 'package:flutter_test/flutter_test.dart';
import 'package:trackit/utils/ids.dart';

void main() {
  test('newId returns a v4 uuid', () {
    expect(
      newId(),
      matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')),
    );
  });

  test('newId never repeats', () {
    final ids = {for (var i = 0; i < 1000; i++) newId()};
    expect(ids, hasLength(1000));
  });
}
