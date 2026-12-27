import 'package:flutter_test/flutter_test.dart';
import 'package:trackit/models/site.dart';

void main() {
  const a = Site(id: 'a', name: 'A');
  const b = Site(id: 'b', name: 'B');
  const archived = Site(id: 'x', name: 'X', archived: true);

  test('picks the last-used site when it is active', () {
    expect(pickActiveSite([a, b], lastUsedId: 'b'), b);
  });

  test('falls back to the first active site when last-used is archived or gone', () {
    expect(pickActiveSite([archived, a, b], lastUsedId: 'x'), a);
    expect(pickActiveSite([a, b], lastUsedId: 'deleted'), a);
    expect(pickActiveSite([a, b], lastUsedId: null), a);
  });

  test('is null when no site is active', () {
    expect(pickActiveSite([], lastUsedId: null), isNull);
    expect(pickActiveSite([archived], lastUsedId: 'x'), isNull);
  });
}
