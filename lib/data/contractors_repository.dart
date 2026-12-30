import '../models/contractor.dart';
import '../utils/names.dart';
import 'pick_list_repository.dart';

/// Reads and writes the `contractors` pick list.
class ContractorsRepository extends PickListRepository<Contractor> {
  ContractorsRepository(super.db)
      : super(
          table: 'contractors',
          references: const [
            (table: 'quotations', column: 'contractor_id'),
            (table: 'contractor_bills', column: 'contractor_id'),
            (table: 'payments', column: 'contractor_id'),
          ],
          fromRow: Contractor.fromRow,
        );

  Future<Contractor> add({required String name, String? tradeId, String? phone}) =>
      insertItem(name, {'trade_id': tradeId, 'phone': blankToNull(phone)});

  Future<void> update(String id, {required String name, String? tradeId, String? phone}) =>
      updateItem(id, name, {'trade_id': tradeId, 'phone': blankToNull(phone)});
}
