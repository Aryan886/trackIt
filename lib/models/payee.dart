import '../utils/names.dart';
import 'contractor.dart';
import 'vendor.dart';

/// Who a payment went to: a contractor, a vendor, or anyone else by a typed
/// name. Each kind fills exactly one `payments` payee column.
sealed class Payee {
  const Payee();
}

class ContractorPayee extends Payee {
  const ContractorPayee(this.id);

  final String id;

  @override
  bool operator ==(Object other) => other is ContractorPayee && other.id == id;

  @override
  int get hashCode => Object.hash(ContractorPayee, id);
}

class VendorPayee extends Payee {
  const VendorPayee(this.id);

  final String id;

  @override
  bool operator ==(Object other) => other is VendorPayee && other.id == id;

  @override
  int get hashCode => Object.hash(VendorPayee, id);
}

/// A typed name ("Tea stall"); it is not a pick-list item.
class NamedPayee extends Payee {
  const NamedPayee(this.name);

  final String name;

  @override
  bool operator ==(Object other) => other is NamedPayee && other.name == name;

  @override
  int get hashCode => Object.hash(NamedPayee, name);
}

/// What typed payee text stands for.
sealed class PayeeResolution {
  const PayeeResolution();
}

class ResolvedPayee extends PayeeResolution {
  const ResolvedPayee(this.payee);

  final Payee payee;

  @override
  bool operator ==(Object other) => other is ResolvedPayee && other.payee == payee;

  @override
  int get hashCode => payee.hashCode;
}

/// The text names both a contractor and a vendor.
class AmbiguousPayee extends PayeeResolution {
  const AmbiguousPayee();
}

/// The text is blank.
class NoPayee extends PayeeResolution {
  const NoPayee();
}

/// Reads [text] as a payee. A name matching one of [contractors] or
/// [vendors], ignoring case and spaces, is that contractor or vendor, so
/// per-payee totals are not split; anything else is a typed name.
PayeeResolution resolvePayee(
  String text, {
  required Iterable<Contractor> contractors,
  required Iterable<Vendor> vendors,
}) {
  final name = tidyName(text);
  if (name.isEmpty) return const NoPayee();
  final key = nameKey(name);
  final contractor = contractors.where((c) => nameKey(c.name) == key).firstOrNull;
  final vendor = vendors.where((v) => nameKey(v.name) == key).firstOrNull;
  return switch ((contractor, vendor)) {
    (_?, _?) => const AmbiguousPayee(),
    (final c?, null) => ResolvedPayee(ContractorPayee(c.id)),
    (null, final v?) => ResolvedPayee(VendorPayee(v.id)),
    (null, null) => ResolvedPayee(NamedPayee(name)),
  };
}
