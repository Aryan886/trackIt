import 'pick_list_item.dart';

/// A supplier: picked on material entries and quotations, and as a payee.
class Vendor implements PickListItem {
  const Vendor({required this.id, required this.name, this.phone, this.archived = false});

  factory Vendor.fromRow(Map<String, Object?> row) => Vendor(
        id: row['id']! as String,
        name: row['name']! as String,
        phone: row['phone'] as String?,
        archived: row['archived'] == 1,
      );

  @override
  final String id;
  @override
  final String name;
  final String? phone;
  @override
  final bool archived;
}
