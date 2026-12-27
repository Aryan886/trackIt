import '../models/trade.dart';
import 'pick_list_repository.dart';

/// Reads and writes the `trades` pick list.
class TradesRepository extends PickListRepository<Trade> {
  TradesRepository(super.db)
      : super(
          table: 'trades',
          references: const [
            (table: 'labour_counts', column: 'trade_id'),
            (table: 'contractor_bills', column: 'trade_id'),
            (table: 'contractors', column: 'trade_id'),
          ],
          fromRow: Trade.fromRow,
        );

  /// Adds a custom trade at the end of the list.
  Future<Trade> add({required String name}) => insertItem(name, {'is_builtin': 0});

  Future<void> update(String id, {required String name}) => updateItem(id, name, const {});
}
