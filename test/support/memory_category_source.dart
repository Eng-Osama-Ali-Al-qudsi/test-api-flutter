import 'package:test_api_flutter/features/categories/data/datasources/category_local_source.dart';
import 'package:test_api_flutter/features/categories/domain/category.dart';

class MemoryCategorySource implements CategoryLocalSource {
  final _data = <String, List<Category>>{};
  @override
  String get engineName => 'Memory (test)';
  @override
  Future<List<Category>> readAll(String scope) async =>
      List.of(_data[scope] ?? []);
  @override
  Future<void> replaceAll(String scope, List<Category> records) async {
    _data[scope] = List.of(records);
  }

  @override
  Future<void> close() async {}
}
