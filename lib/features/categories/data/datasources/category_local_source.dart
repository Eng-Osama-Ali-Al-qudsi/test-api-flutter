import '../../domain/category.dart';

/// Both engines implement identical snapshot semantics. Every replacement is
/// atomic, including rollback metadata and pending deletes. Scope is per account.
abstract interface class CategoryLocalSource {
  String get engineName;
  Future<List<Category>> readAll(String scope);
  Future<void> replaceAll(String scope, List<Category> records);
  Future<void> close();
}
