import 'package:flutter_test/flutter_test.dart';
import 'package:test_api_flutter/core/enums/sync_status.dart';
import 'package:test_api_flutter/features/categories/domain/category.dart';
import 'package:test_api_flutter/features/categories/domain/category_repository_contract.dart';
import 'package:test_api_flutter/features/categories/presentation/category_controller.dart';
import 'package:test_api_flutter/core/errors/api_error_handler.dart';

class FakeCategories implements CategoryRepositoryContract {
  final items = <Category>[];
  bool fail = false;
  @override
  Future<List<Category>> list() async {
    if (fail) throw const ApiFailure('Offline');
    return List.of(items);
  }

  @override
  Future<void> create(String name) async {
    items.add(Category(id: '1', name: name));
  }

  @override
  Future<void> update(String id, String name) async {
    items[0] = Category(id: id, name: name);
  }

  @override
  Future<void> delete(String id) async {
    items.removeWhere((item) => item.id == id);
  }
}

void main() {
  test('filters by state and ID, sorts and clears filters', () async {
    final repo = FakeCategories();
    repo.items.addAll(const [
      Category(id: 'a', name: 'Alpha', serverId: '123'),
      Category(id: 'b', name: 'Zulu', syncStatus: SyncStatus.pendingCreate),
    ]);
    final controller = CategoryController(repo);
    await controller.load();
    controller.descending.value = true;
    expect(controller.filtered.map((c) => c.name), ['Zulu', 'Alpha']);
    controller.statusFilter.value = SyncStatus.pendingCreate;
    expect(controller.filtered.single.name, 'Zulu');
    controller.resetFilters();
    controller.query.value = '123';
    expect(controller.filtered.single.name, 'Alpha');
  });
  test(
    'controller empty, create, search, update, delete and error states',
    () async {
      final repo = FakeCategories();
      final controller = CategoryController(repo);
      await controller.load();
      expect(controller.categories, isEmpty);
      expect(controller.loading.value, false);
      expect(await controller.create('Books'), true);
      expect(controller.categories.single.name, 'Books');
      controller.query.value = 'not found';
      expect(controller.filtered, isEmpty);
      controller.query.value = 'book';
      expect(controller.filtered.length, 1);
      expect(await controller.updateCategory('1', 'Art'), true);
      expect(controller.categories.single.name, 'Art');
      expect(await controller.delete('1'), true);
      expect(controller.categories, isEmpty);
      repo.fail = true;
      await controller.load();
      expect(controller.error.value, 'Offline');
      expect(controller.loading.value, false);
    },
  );
}
