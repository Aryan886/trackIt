import 'pick_list_item.dart';

/// A labour or work contractor: picked on bills and as a payee.
class Contractor implements PickListItem {
  const Contractor({
    required this.id,
    required this.name,
    this.tradeId,
    this.phone,
    this.archived = false,
  });

  factory Contractor.fromRow(Map<String, Object?> row) => Contractor(
        id: row['id']! as String,
        name: row['name']! as String,
        tradeId: row['trade_id'] as String?,
        phone: row['phone'] as String?,
        archived: row['archived'] == 1,
      );

  @override
  final String id;
  @override
  final String name;

  /// Optional; prefills the trade on this contractor's bills.
  final String? tradeId;
  final String? phone;
  @override
  final bool archived;
}
