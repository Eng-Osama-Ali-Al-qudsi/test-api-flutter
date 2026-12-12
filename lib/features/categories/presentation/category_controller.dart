import 'dart:async';
import 'package:get/get.dart';
import '../../../core/enums/sync_status.dart';
import '../../../core/errors/api_error_handler.dart';
import '../../../core/services/network_service.dart';
import '../domain/category.dart';
import '../domain/category_repository_contract.dart';

class CategoryController extends GetxController {
  CategoryController(this._repository, {NetworkService? network})
    : _network = network;
  final CategoryRepositoryContract _repository;
  final NetworkService? _network;
  OfflineCategoryRepositoryContract? get _offline {
    final repository = _repository;
    return repository is OfflineCategoryRepositoryContract ? repository : null;
  }

  final categories = <Category>[].obs;
  final records = <Category>[].obs;
  final loading = true.obs;
  final saving = false.obs;
  final syncing = false.obs;
  final error = RxnString();
  final mutationError = RxnString();
  final syncMessage = RxnString();
  final syncCounts = Rxn<List<int>>();
  String get syncSummary {
    final counts = syncCounts.value;
    return counts == null
        ? (syncMessage.value ?? '').tr
        : '@sent sent • @reverted reverted • @pending pending'.trParams({
            'sent': '${counts[0]}',
            'reverted': '${counts[1]}',
            'pending': '${counts[2]}',
          });
  }

  final syncIssues = <String>[].obs;
  final lastSynced = Rxn<DateTime>();
  final query = ''.obs;
  final statusFilter = Rxn<SyncStatus>();
  final descending = false.obs;
  void resetFilters() {
    query.value = '';
    statusFilter.value = null;
    descending.value = false;
  }

  Worker? _worker;
  bool _fetching = false;
  bool _syncRequested = false;

  String get engineName => _offline?.engineName ?? 'Remote';
  bool get online => _network?.isOnline.value ?? true;
  bool get busy => loading.value || saving.value || syncing.value;
  int get syncedCount =>
      records.where((c) => c.syncStatus == SyncStatus.synced).length;
  int get pendingCount =>
      records.where((c) => c.syncStatus != SyncStatus.synced).length;
  int get pendingDeleteCount =>
      records.where((c) => c.syncStatus == SyncStatus.pendingDelete).length;
  List<Category> get filtered {
    final search = query.value.trim().toLowerCase();
    final status = statusFilter.value;
    final result = categories
        .where(
          (c) =>
              (status == null || c.syncStatus == status) &&
              (c.name.toLowerCase().contains(search) ||
                  (c.serverId?.contains(search) ?? false)),
        )
        .toList();
    result.sort(
      (a, b) => descending.value
          ? b.name.toLowerCase().compareTo(a.name.toLowerCase())
          : a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );
    return result;
  }

  List<Category> get confirmedRecords => records
      .where((r) => r.syncStatus == SyncStatus.synced && r.serverId != null)
      .toList();

  @override
  void onInit() {
    super.onInit();
    final network = _network;
    if (network != null) {
      _worker = ever<bool>(network.isOnline, (online) {
        if (online) unawaited(sync());
      });
    }
    unawaited(load());
  }

  Future<void> _readLocal() async {
    final result = await (_offline?.allRecords() ?? _repository.list());
    if (isClosed) return;
    records.assignAll(result);
    final visible =
        result.where((r) => r.syncStatus != SyncStatus.pendingDelete).toList()
          ..sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
          );
    categories.assignAll(visible);
  }

  Future<void> load() async {
    if (_fetching || syncing.value || saving.value || isClosed) return;
    _fetching = true;
    loading.value = true;
    error.value = null;
    var loaded = false;
    try {
      await _readLocal();
      loaded = true;
    } catch (e) {
      if (!isClosed) error.value = ApiErrorHandler.parse(e).message;
    } finally {
      _fetching = false;
      if (!isClosed) loading.value = false;
    }
    if (loaded && !isClosed && _offline != null && online) await sync();
  }

  @override
  Future<void> refresh() async {
    if (busy || isClosed) return;
    final network = _network;
    if (network != null) await network.check();
    if (!isClosed && !syncing.value) await load();
  }

  Future<void> sync() async {
    final repository = _offline;
    if (repository == null || isClosed || !online) return;
    if (_fetching || saving.value) {
      _syncRequested = true;
      return;
    }
    if (syncing.value) {
      _syncRequested = true;
      return;
    }
    _syncRequested = false;
    syncing.value = true;
    syncMessage.value = null;
    syncCounts.value = null;
    syncIssues.clear();
    try {
      final report = await repository.sync();
      if (isClosed) return;
      await _readLocal();
      if (isClosed) return;
      error.value = null;
      syncIssues.assignAll(report.messages);
      if (report.pulled) lastSynced.value = DateTime.now();
      syncCounts.value = [report.pushed, report.rolledBack, report.pending];
      syncMessage.value =
          '${report.pushed} sent • ${report.rolledBack} reverted • ${report.pending} pending';
    } catch (e) {
      if (!isClosed) {
        syncIssues.assignAll([ApiErrorHandler.parse(e).message]);
        syncMessage.value = 'Sync interrupted. Local changes are retained.';
        try {
          await _readLocal();
        } catch (_) {
          /* Keep last readable UI. */
        }
      }
    } finally {
      if (!isClosed) {
        syncing.value = false;
        if (_syncRequested && online) {
          _syncRequested = false;
          unawaited(sync());
        }
      }
    }
  }

  Future<bool> _mutate(
    Future<void> Function() action, {
    bool push = true,
  }) async {
    if (saving.value || _fetching || syncing.value || isClosed) return false;
    saving.value = true;
    mutationError.value = null;
    var success = false;
    try {
      await action();
      if (!isClosed) await _readLocal();
      if (!isClosed) error.value = null;
      success = true;
    } catch (e) {
      if (!isClosed) mutationError.value = ApiErrorHandler.parse(e).message;
    } finally {
      if (!isClosed) saving.value = false;
    }
    if (!isClosed &&
        _offline != null &&
        online &&
        ((success && push) || _syncRequested)) {
      unawaited(sync());
    }
    return success;
  }

  Future<bool> create(String name) => _mutate(() => _repository.create(name));
  Future<bool> updateCategory(String id, String name) =>
      _mutate(() => _repository.update(id, name));
  Future<bool> delete(String id) => _mutate(() => _repository.delete(id));
  Future<bool> removeLocal(String id) =>
      _mutate(() => _offline!.removeLocal(id), push: false);
  Future<bool> retryCreate(String id) =>
      _mutate(() => _offline!.retryUncertainCreate(id));
  Future<bool> linkCreate(String id, String serverId) =>
      _mutate(() => _offline!.linkUncertainCreate(id, serverId));

  @override
  void onClose() {
    _worker?.dispose();
    super.onClose();
  }
}
