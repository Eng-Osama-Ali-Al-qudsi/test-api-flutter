import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_api_flutter/core/enums/sync_status.dart';
import 'package:test_api_flutter/core/errors/api_error_handler.dart';
import 'package:test_api_flutter/features/categories/data/datasources/category_remote_source.dart';
import 'package:test_api_flutter/features/categories/data/offline_category_repository.dart';
import 'package:test_api_flutter/features/categories/domain/category.dart';
import 'support/memory_category_source.dart';
import 'support/memory_store.dart';

class FakeRemote implements CategoryRemoteSource {
  final data = <String, Category>{};
  final calls = <String>[];
  ApiFailure? createFailure, updateFailure, deleteFailure, pullFailure;
  bool commitBeforeFailure = false;
  Completer<void>? createGate;
  int next = 1;
  void seed(String id, String name) =>
      data[id] = Category(id: id, name: name, serverId: id);
  @override
  Future<List<Category>> list() async {
    calls.add('GET');
    if (pullFailure != null) throw pullFailure!;
    return data.values.toList();
  }

  @override
  Future<Category> createRemote(String name, String operationId) async {
    calls.add('POST');
    await createGate?.future;
    if (createFailure != null && !commitBeforeFailure) throw createFailure!;
    final id = 'new-${next++}';
    seed(id, name);
    if (createFailure != null) throw createFailure!;
    return data[id]!;
  }

  @override
  Future<void> update(String id, String name) async {
    calls.add('PUT:$id');
    if (updateFailure != null) throw updateFailure!;
    seed(id, name);
  }

  @override
  Future<void> delete(String id) async {
    calls.add('DELETE:$id');
    if (deleteFailure != null) throw deleteFailure!;
    data.remove(id);
  }
}

void main() {
  late MemoryStore store;
  late MemoryCategorySource local;
  late FakeRemote remote;
  late OfflineCategoryRepository repo;
  late bool online;
  int serial = 0;
  OfflineCategoryRepository makeRepo() => OfflineCategoryRepository(
    local,
    remote,
    store,
    isOnline: () => online,
    newId: () => 'test-${serial++}',
  );
  setUp(() async {
    store = MemoryStore();
    await store.save(accessToken: 'token', userEmail: 'a@example.com');
    local = MemoryCategorySource();
    remote = FakeRemote();
    online = false;
    repo = makeRepo();
  });

  test(
    'offline CRUD survives repository reconstruction; no remote calls',
    () async {
      await repo.create('  Books  ');
      final id = (await repo.list()).single.id;
      await repo.update(id, 'Art');
      repo = makeRepo();
      expect((await repo.list()).single.name, 'Art');
      expect((await repo.list()).single.syncStatus, SyncStatus.pendingCreate);
      await repo.delete(id);
      expect(await repo.allRecords(), isEmpty);
      expect(remote.calls, isEmpty);
    },
  );

  test('push then pull; local identity is stable; no duplicate POST', () async {
    await repo.create('Books');
    final localId = (await repo.list()).single.id;
    remote.seed('external', 'Remote category');
    online = true;
    final report = await repo.sync();
    expect(remote.calls, ['POST', 'GET']);
    expect(report.pushed, 1);
    expect(report.pulled, true);
    final created = (await repo.list()).firstWhere((r) => r.id == localId);
    expect(created.serverId, 'new-1');
    expect(created.syncStatus, SyncStatus.synced);
    expect((await repo.list()).length, 2);
    await repo.sync();
    expect(remote.calls.where((c) => c == 'POST').length, 1);
  });

  test('update coalesces and rolls back to original snapshot on 400', () async {
    remote.seed('7', 'Original');
    online = true;
    await repo.sync();
    final id = (await repo.list()).single.id;
    online = false;
    await repo.update(id, 'Intermediate');
    await repo.update(id, 'Final');
    expect((await repo.list()).single.originalName, 'Original');
    remote.updateFailure = const ApiFailure('Invalid', statusCode: 400);
    online = true;
    final report = await repo.sync();
    expect(report.rolledBack, 1);
    expect((await repo.list()).single.name, 'Original');
    expect((await repo.list()).single.syncStatus, SyncStatus.synced);
  });

  test('rejected create 422 is removed from cache', () async {
    await repo.create('Invalid');
    remote.createFailure = const ApiFailure('Rejected', statusCode: 422);
    online = true;
    expect((await repo.sync()).rolledBack, 1);
    expect(await repo.list(), isEmpty);
  });

  test(
    'delete tombstone hidden, 403 restores, successful retry removes',
    () async {
      remote.seed('7', 'Books');
      online = true;
      await repo.sync();
      final id = (await repo.list()).single.id;
      online = false;
      await repo.delete(id);
      expect(await repo.list(), isEmpty);
      expect(
        (await repo.allRecords()).single.syncStatus,
        SyncStatus.pendingDelete,
      );
      online = true;
      remote.deleteFailure = const ApiFailure('Forbidden', statusCode: 403);
      expect((await repo.sync()).rolledBack, 1);
      expect((await repo.list()).single.name, 'Books');
      await repo.delete(id);
      remote.deleteFailure = null;
      expect((await repo.sync()).pushed, 1);
      expect(await repo.allRecords(), isEmpty);
    },
  );

  test('404 delete is idempotently accepted', () async {
    remote.seed('7', 'Books');
    online = true;
    await repo.sync();
    await repo.delete((await repo.list()).single.id);
    remote.data.clear();
    remote.deleteFailure = const ApiFailure('Not found', statusCode: 404);
    expect((await repo.sync()).pushed, 1);
    expect(await repo.allRecords(), isEmpty);
  });

  test(
    'transient PUT preserves local edit even when pull contains old server value',
    () async {
      remote.seed('7', 'Original');
      online = true;
      await repo.sync();
      await repo.update((await repo.list()).single.id, 'Local');
      remote.updateFailure = const ApiFailure('Unavailable', statusCode: 503);
      final report = await repo.sync();
      expect(report.pending, 1);
      expect((await repo.list()).single.name, 'Local');
      expect((await repo.list()).single.syncStatus, SyncStatus.pendingUpdate);
      remote.updateFailure = null;
      await repo.sync();
      expect(remote.data['7']!.name, 'Local');
    },
  );

  test(
    'local-only remove sends no DELETE and next pull restores server row',
    () async {
      remote.seed('7', 'Books');
      online = true;
      await repo.sync();
      await repo.removeLocal((await repo.list()).single.id);
      expect(await repo.list(), isEmpty);
      await repo.sync();
      expect((await repo.list()).single.name, 'Books');
      expect(remote.calls, ['GET', 'GET']);
    },
  );

  test(
    'uncertain POST after commit is never blindly retried across restart; explicit link',
    () async {
      await repo.create('Books');
      final localId = (await repo.list()).single.id;
      remote.createFailure = const ApiFailure('Timeout');
      remote.commitBeforeFailure = true;
      online = true;
      await repo.sync();
      repo = makeRepo();
      await repo.sync();
      final rows = await repo.allRecords();
      expect(rows.firstWhere((r) => r.id == localId).createUncertain, true);
      expect(remote.calls.where((c) => c == 'POST').length, 1);
      await repo.linkUncertainCreate(localId, 'new-1');
      expect((await repo.list()).single.serverId, 'new-1');
      expect((await repo.list()).single.createUncertain, false);
    },
  );

  test(
    '429 rejects POST without commit and keeps it eligible for retry',
    () async {
      await repo.create('Books');
      online = true;
      remote.createFailure = const ApiFailure('Throttled', statusCode: 429);
      await repo.sync();
      expect((await repo.list()).single.createUncertain, false);
      expect(remote.calls, ['POST']);
      remote.createFailure = null;
      await repo.sync();
      expect((await repo.list()).single.syncStatus, SyncStatus.synced);
    },
  );

  test('401 keeps pending creation instead of discarding it', () async {
    await repo.create('Books');
    online = true;
    remote.createFailure = const ApiFailure('Unauthorized', statusCode: 401);
    await repo.sync();
    expect((await repo.list()).single.syncStatus, SyncStatus.pendingCreate);
    expect((await repo.list()).single.createUncertain, false);
  });

  test('concurrent sync requests share one push/pull', () async {
    await repo.create('Books');
    online = true;
    remote.createGate = Completer<void>();
    final first = repo.sync();
    final second = repo.sync();
    await Future<void>.delayed(Duration.zero);
    remote.createGate!.complete();
    await Future.wait([first, second]);
    expect(remote.calls, ['POST', 'GET']);
  });

  test('switching accounts keeps outboxes isolated', () async {
    await repo.create('Account A');
    await store.clear();
    await store.save(accessToken: 'b', userEmail: 'b@example.com');
    expect(await repo.list(), isEmpty);
    await repo.create('Account B');
    await store.clear();
    await store.save(accessToken: 'a', userEmail: 'A@example.com');
    expect((await repo.list()).single.name, 'Account A');
  });

  test('server pull failure never deletes cached records', () async {
    remote.seed('7', 'Books');
    online = true;
    await repo.sync();
    remote.data.clear();
    remote.pullFailure = const ApiFailure('Unavailable', statusCode: 503);
    expect((await repo.sync()).pulled, false);
    expect((await repo.list()).single.name, 'Books');
  });

  test(
    'account changes while push in flight stop remaining requests',
    () async {
      await repo.create('A1');
      await repo.create('A2');
      online = true;
      remote.createGate = Completer<void>();
      final future = repo.sync();
      // Wait until the first request is definitely dispatched.
      for (var i = 0; i < 30 && remote.calls.isEmpty; i++) {
        await Future<void>.delayed(Duration.zero);
      }
      expect(remote.calls, ['POST']);
      await store.clear();
      await store.save(accessToken: 'b', userEmail: 'b@example.com');
      remote.createGate!.complete();
      await future;
      expect(remote.calls, ['POST']);
      expect(await repo.list(), isEmpty);
    },
  );
}
