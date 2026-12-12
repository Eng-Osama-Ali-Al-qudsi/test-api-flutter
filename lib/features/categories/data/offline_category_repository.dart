import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:uuid/uuid.dart';
import '../../../core/constants/api_config.dart';
import '../../../core/enums/sync_status.dart';
import '../../../core/errors/api_error_handler.dart';
import '../../../core/services/token_storage_service.dart';
import '../domain/category.dart';
import '../domain/category_repository_contract.dart';
import 'datasources/category_local_source.dart';
import 'datasources/category_remote_source.dart';

/// Local storage is authoritative for presentation. A single operation queue
/// serializes changes and sync for the entire app (including account changes).
class OfflineCategoryRepository implements OfflineCategoryRepositoryContract {
  OfflineCategoryRepository(
    this.local,
    this.remote,
    this.store, {
    required this.isOnline,
    String Function()? newId,
  }) : _newId = newId ?? const Uuid().v4;

  final CategoryLocalSource local;
  final CategoryRemoteSource remote;
  final SessionStore store;
  final bool Function() isOnline;
  final String Function() _newId;
  Future<void> _tail = Future.value();
  Future<SyncReport>? _activeSync;
  String? _activeScope;

  @override
  String get engineName => local.engineName;

  String _scope() {
    final email = store.userEmail;
    if (!store.hasSession || email == null || email.trim().isEmpty) {
      throw const ApiFailure('Sign in to access your workspace.');
    }
    return sha256
        .convert(
          utf8.encode(
            jsonEncode([ApiConfig.baseUrl, email.trim().toLowerCase()]),
          ),
        )
        .toString();
  }

  bool _isCurrent(String scope) {
    try {
      return _scope() == scope;
    } catch (_) {
      return false;
    }
  }

  void _requireCurrent(String scope) {
    if (!_isCurrent(scope)) throw const ApiFailure('The account has changed.');
  }

  Future<T> _serial<T>(Future<T> Function() action) {
    final result = _tail.then((_) => action());
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return result;
  }

  Future<T> _scoped<T>(Future<T> Function(String scope) action) async {
    final scope = _scope();
    return _serial(() async {
      _requireCurrent(scope);
      final result = await action(scope);
      _requireCurrent(scope);
      return result;
    });
  }

  @override
  Future<List<Category>> allRecords() =>
      _scoped((scope) => local.readAll(scope));
  @override
  Future<List<Category>> list() async => (await allRecords())
      .where((r) => r.syncStatus != SyncStatus.pendingDelete)
      .toList();

  String _validate(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw const ApiFailure('Enter a category name.');
    if (trimmed.length > 100) {
      throw const ApiFailure('Category name must not exceed 100 characters.');
    }
    return trimmed;
  }

  Future<void> _change(void Function(List<Category>) action) =>
      _scoped((scope) async {
        final rows = await local.readAll(scope);
        _requireCurrent(scope);
        action(rows);
        await local.replaceAll(scope, rows);
      });

  int _index(List<Category> rows, String id) {
    final i = rows.indexWhere((r) => r.id == id);
    if (i < 0) {
      throw const ApiFailure('This category no longer exists locally.');
    }
    return i;
  }

  void _checkEditable(Category r) {
    if (r.syncStatus == SyncStatus.pendingDelete || r.createUncertain) {
      throw const ApiFailure(
        'Resolve the pending operation before changing this category.',
      );
    }
  }

  @override
  Future<void> create(String name) => _change((rows) {
    rows.add(
      Category(
        id: 'local:${_newId()}',
        name: _validate(name),
        syncStatus: SyncStatus.pendingCreate,
      ),
    );
  });

  @override
  Future<void> update(String id, String name) => _change((rows) {
    final i = _index(rows, id);
    final old = rows[i];
    _checkEditable(old);
    final next = _validate(name);
    if (old.name == next) return;
    final isNew = old.syncStatus == SyncStatus.pendingCreate;
    final original = isNew ? null : old.originalName ?? old.name;
    rows[i] = Category(
      id: old.id,
      name: next,
      serverId: old.serverId,
      syncStatus: isNew
          ? SyncStatus.pendingCreate
          : (next == original ? SyncStatus.synced : SyncStatus.pendingUpdate),
      originalName: next == original ? null : original,
    );
  });

  @override
  Future<void> delete(String id) => _change((rows) {
    final i = _index(rows, id);
    final old = rows[i];
    if (old.syncStatus == SyncStatus.pendingDelete) return;
    _checkEditable(old);
    if (old.syncStatus == SyncStatus.pendingCreate) {
      rows.removeAt(i); // Never posted: cancel locally, no invalid DELETE.
    } else {
      rows[i] = Category(
        id: old.id,
        name: old.name,
        serverId: old.serverId,
        syncStatus: SyncStatus.pendingDelete,
        originalName: old.originalName ?? old.name,
      );
    }
  });

  @override
  Future<void> removeLocal(String id) => _change((rows) {
    final i = _index(rows, id);
    final r = rows[i];
    _checkEditable(r);
    if (r.syncStatus == SyncStatus.pendingUpdate) {
      throw const ApiFailure(
        'Sync the pending edit before removing the local copy.',
      );
    }
    rows.removeAt(i);
  });

  @override
  Future<void> retryUncertainCreate(String id) => _change((rows) {
    final i = _index(rows, id);
    final r = rows[i];
    if (r.syncStatus != SyncStatus.pendingCreate || !r.createUncertain) {
      throw const ApiFailure('No uncertain creation to retry.');
    }
    rows[i] = r.withUncertain(false);
  });

  @override
  Future<void> linkUncertainCreate(String id, String serverId) =>
      _change((rows) {
        final i = _index(rows, id);
        final r = rows[i];
        final j = rows.indexWhere(
          (x) => x.serverId == serverId && x.syncStatus == SyncStatus.synced,
        );
        if (!r.createUncertain ||
            r.syncStatus != SyncStatus.pendingCreate ||
            j < 0) {
          throw const ApiFailure(
            'Refresh and select a confirmed server record first.',
          );
        }
        final target = rows[j];
        rows[i] = r.confirmed(serverId, target.name);
        rows.removeAt(j);
      });

  @override
  Future<SyncReport> sync() async {
    final scope = _scope();
    if (_activeSync != null && _activeScope == scope) return _activeSync!;
    final future = _serial(() => _syncScope(scope));
    _activeScope = scope;
    _activeSync = future;
    try {
      return await future;
    } finally {
      if (identical(_activeSync, future)) {
        _activeSync = null;
        _activeScope = null;
      }
    }
  }

  bool _permanent(int? code) =>
      code != null &&
      code >= 400 &&
      code < 500 &&
      !{401, 408, 425, 429}.contains(code);
  bool _rejectedWithoutCommit(int? code) =>
      code == 401 || code == 425 || code == 429;

  Future<SyncReport> _syncScope(String scope) async {
    _requireCurrent(scope);
    var rows = await local.readAll(scope);
    final messages = <String>[];
    var pushed = 0;
    var rolledBack = 0;
    var pulled = false;
    var stopPush = false;
    var allowPull = true;

    // Phase 1: push durable pending operations. Re-read after each commit.
    for (final id
        in rows
            .where((r) => r.syncStatus != SyncStatus.synced)
            .map((r) => r.id)
            .toList()) {
      if (!_isCurrent(scope) || !isOnline() || stopPush) break;
      final i = _index(rows, id);
      var r = rows[i];
      if (r.createUncertain) {
        messages.add(
          '${r.name}: creation needs review; automatic POST retry blocked.',
        );
        continue;
      }
      if (r.syncStatus == SyncStatus.pendingCreate) {
        // Write-ahead flag: if app dies after POST, we cannot safely retry it.
        r = r.withUncertain(true);
        rows[i] = r;
        await local.replaceAll(scope, rows);
        if (!_isCurrent(scope) || !isOnline()) {
          rows[i] = r.withUncertain(false); // POST has not been dispatched.
          await local.replaceAll(scope, rows);
          break;
        }
      }
      ApiFailure? failure;
      Category? created;
      try {
        switch (r.syncStatus) {
          case SyncStatus.pendingCreate:
            created = await remote.createRemote(r.name, r.id);
            if (created.serverId == null && created.id.isEmpty) {
              throw const ApiFailure('Creation response is missing an ID.');
            }
            break;
          case SyncStatus.pendingUpdate:
            await remote.update(r.serverId!, r.name);
            break;
          case SyncStatus.pendingDelete:
            await remote.delete(r.serverId!);
            break;
          case SyncStatus.synced:
            break;
        }
      } catch (e) {
        failure = ApiErrorHandler.parse(e);
      }

      if (failure == null ||
          (r.syncStatus == SyncStatus.pendingDelete &&
              failure.statusCode == 404)) {
        if (r.syncStatus == SyncStatus.pendingDelete) {
          rows.removeAt(i);
        } else if (created != null) {
          final remoteId = created.serverId ?? created.id;
          // A previously pulled copy may already exist after explicit review.
          if (rows.any((x) => x.id != r.id && x.serverId == remoteId)) {
            messages.add(
              '${r.name}: server ID already exists locally; review the creation.',
            );
            continue;
          }
          rows[i] = r.confirmed(remoteId, created.name);
        } else {
          rows[i] = r.confirmed(r.serverId!, r.name);
        }
        pushed++;
      } else if (_permanent(failure.statusCode)) {
        // Revert to last confirmed snapshot; remove a rejected new record.
        if (r.syncStatus == SyncStatus.pendingCreate) {
          rows.removeAt(i);
        } else {
          rows[i] = r.confirmed(r.serverId!, r.originalName ?? r.name);
        }
        rolledBack++;
        messages.add('${r.name}: reverted — ${failure.message}');
      } else {
        // Transport/5xx are not proof that a POST failed. PUT/DELETE are
        // idempotent under the existing API contract and can be retried.
        if (r.syncStatus == SyncStatus.pendingCreate &&
            _rejectedWithoutCommit(failure.statusCode)) {
          rows[i] = r.withUncertain(false);
        }
        messages.add('${r.name}: ${failure.message}');
        stopPush = true;
        if (failure.statusCode == 401 ||
            failure.statusCode == 429 ||
            failure.statusCode == 425) {
          allowPull = false;
        }
      }
      // Do not catch storage failures as HTTP failures; the write-ahead flag
      // survives an unsuccessful commit. Never issue another POST blindly.
      await local.replaceAll(scope, rows);
    }

    // Phase 2: pull complete server list and merge by server ID. Pending
    // local changes (including tombstones) always win until push settles.
    if (_isCurrent(scope) && isOnline() && allowPull) {
      List<Category>? remoteRows;
      try {
        remoteRows = await remote.list();
      } catch (e) {
        messages.add(ApiErrorHandler.parse(e).message);
      }
      if (remoteRows != null && _isCurrent(scope)) {
        final remoteById = <String, Category>{
          for (final r in remoteRows) (r.serverId ?? r.id): r,
        };
        final merged = <Category>[];
        for (final row in rows) {
          final serverId = row.serverId;
          if (row.syncStatus != SyncStatus.synced) {
            merged.add(row);
            if (serverId != null) remoteById.remove(serverId);
          } else if (serverId != null && remoteById.containsKey(serverId)) {
            final fetched = remoteById.remove(serverId)!;
            merged.add(row.confirmed(serverId, fetched.name));
          }
          // Synced rows missing from complete server snapshot are removed.
        }
        for (final entry in remoteById.entries) {
          merged.add(
            Category(
              id: 'server:${entry.key}',
              name: entry.value.name,
              serverId: entry.key,
            ),
          );
        }
        await local.replaceAll(scope, merged);
        rows = merged;
        pulled = true;
      }
    }
    return SyncReport(
      pushed: pushed,
      rolledBack: rolledBack,
      pulled: pulled,
      pending: rows.where((r) => r.syncStatus != SyncStatus.synced).length,
      messages: messages,
    );
  }
}
