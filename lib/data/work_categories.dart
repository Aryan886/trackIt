import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/pick_list_item.dart';
import 'pick_list_repository.dart';
import 'pick_list_state.dart';
import 'providers.dart';

class WorkCategory implements PickListItem {
  WorkCategory.fromRow(Map<String, Object?> row)
    : id = row['id'] as String,
      name = row['name'] as String,
      archived = row['archived'] == 1;

  @override
  final String id;
  @override
  final String name;
  @override
  final bool archived;
}

class WorkCategoriesRepository extends PickListRepository<WorkCategory> {
  WorkCategoriesRepository(super.db)
    : super(
        table: 'work_categories',
        references: const [(table: 'quotations', column: 'work_category_id')],
        fromRow: WorkCategory.fromRow,
      );
}

final _repository = Provider((ref) => WorkCategoriesRepository(ref.watch(databaseProvider)));
final workCategoriesProvider = AsyncNotifierProvider<WorkCategoriesNotifier, List<WorkCategory>>(
  WorkCategoriesNotifier.new,
);

class WorkCategoriesNotifier extends PickListNotifier<WorkCategory, WorkCategoriesRepository> {
  @override
  Provider<WorkCategoriesRepository> get repositoryProvider => _repository;

  Future<WorkCategory> add(String name) => change(() => repository.insertItem(name, {'is_builtin': 0}));
  Future<void> edit(String id, String name) => change(() => repository.updateItem(id, name, const {}));
}
