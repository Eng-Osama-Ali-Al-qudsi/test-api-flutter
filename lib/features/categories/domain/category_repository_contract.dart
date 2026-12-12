import 'category.dart';

abstract interface class CategoryRepositoryContract {
  Future<List<Category>> list();
  Future<void> create(String name);
  Future<void> update(String id, String name);
  Future<void> delete(String id);
}

class SyncReport {
  const SyncReport({
    this.pushed = 0,
    this.rolledBack = 0,
    this.pending = 0,
    this.pulled = false,
    this.messages = const [],
  });
  final int pushed;
  final int rolledBack;
  final int pending;
  final bool pulled;
  final List<String> messages;
}

abstract interface class OfflineCategoryRepositoryContract
    implements CategoryRepositoryContract {
  String get engineName;
  Future<List<Category>> allRecords();
  Future<SyncReport> sync();
  Future<void> removeLocal(String id);
  Future<void> retryUncertainCreate(String id);
  Future<void> linkUncertainCreate(String id, String serverId);
}
