import '../models/vendor.dart';
import '../utils/names.dart';
import 'pick_list_repository.dart';

/// Reads and writes the `vendors` pick list.
class VendorsRepository extends PickListRepository<Vendor> {
  VendorsRepository(super.db)
      : super(
          table: 'vendors',
          references: const [
            (table: 'material_logs', column: 'vendor_id'),
            (table: 'quotations', column: 'vendor_id'),
            (table: 'payments', column: 'vendor_id'),
          ],
          fromRow: Vendor.fromRow,
        );

  Future<Vendor> add({required String name, String? phone}) =>
      insertItem(name, {'phone': blankToNull(phone)});

  Future<void> update(String id, {required String name, String? phone}) =>
      updateItem(id, name, {'phone': blankToNull(phone)});
}
