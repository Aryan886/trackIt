import 'package:flutter_test/flutter_test.dart';
import 'package:trackit/models/contractor.dart';
import 'package:trackit/models/payee.dart';
import 'package:trackit/models/vendor.dart';

void main() {
  const contractors = [Contractor(id: 'c1', name: 'Ramesh Patil'), Contractor(id: 'c2', name: 'Sai Builders')];
  const vendors = [Vendor(id: 'v1', name: 'Shree Traders'), Vendor(id: 'v2', name: 'Sai Builders')];

  PayeeResolution resolve(String text) => resolvePayee(text, contractors: contractors, vendors: vendors);

  test('a name matching one contractor, ignoring case and spaces, is that contractor', () {
    expect(resolve('  ramesh   PATIL '), const ResolvedPayee(ContractorPayee('c1')));
  });

  test('a name matching one vendor is that vendor', () {
    expect(resolve('shree traders'), const ResolvedPayee(VendorPayee('v1')));
  });

  test('any other name is a typed payee, tidied', () {
    expect(resolve('  Tea   stall '), const ResolvedPayee(NamedPayee('Tea stall')));
  });

  test('a name matching both a contractor and a vendor is ambiguous', () {
    expect(resolve('sai builders'), isA<AmbiguousPayee>());
  });

  test('blank text is no payee', () {
    expect(resolve('   '), isA<NoPayee>());
  });
}
