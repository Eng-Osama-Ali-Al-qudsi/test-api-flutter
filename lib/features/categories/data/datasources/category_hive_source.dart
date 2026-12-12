import 'dart:convert';
import 'package:hive/hive.dart';
import '../../domain/category.dart';
import 'category_local_source.dart';

/// One durable Hive value per account; no multi-key partial writes.
class CategoryHiveSource implements CategoryLocalSource {
  CategoryHiveSource(this.box);
  final Box<String> box;
  @override
  String get engineName => 'Hive / NoSQL';
  @override
  Future<List<Category>> readAll(String scope) async {
    final value = box.get(scope);
    if (value == null) return [];
    return (jsonDecode(value) as List<dynamic>)
        .map((item) => Category.fromLocalJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> replaceAll(String scope, List<Category> records) async {
    await box.put(
      scope,
      jsonEncode(records.map((r) => r.toLocalJson()).toList()),
    );
    await box.flush();
  }

  @override
  Future<void> close() => box.close();
}
