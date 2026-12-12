import '../domain/category_repository_contract.dart';
import 'datasources/category_remote_source.dart';

/// Week-six adapter retained for backwards-compatible API contract tests.
/// The production binding now registers OfflineCategoryRepository instead.
class CategoryRepository extends DioCategoryRemoteSource
    implements CategoryRepositoryContract {
  CategoryRepository(super.dio);
}
