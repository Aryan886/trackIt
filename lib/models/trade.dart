import 'pick_list_item.dart';

/// A kind of worker: Mason, Helper, ... Labour counts, contractors and
/// bills point at one.
class Trade implements PickListItem {
  const Trade({required this.id, required this.name, this.archived = false});

  factory Trade.fromRow(Map<String, Object?> row) => Trade(
        id: row['id']! as String,
        name: row['name']! as String,
        archived: row['archived'] == 1,
      );

  @override
  final String id;
  @override
  final String name;
  @override
  final bool archived;
}
