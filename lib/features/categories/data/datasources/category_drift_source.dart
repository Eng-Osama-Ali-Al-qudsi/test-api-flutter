import 'package:drift/drift.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/enums/sync_status.dart';
import '../../domain/category.dart';
import 'category_local_source.dart';

class CategoryDriftSource implements CategoryLocalSource {
  CategoryDriftSource(this.database);
  final AppDatabase database;
  @override
  String get engineName => 'Drift / SQLite';

  @override
  Future<List<Category>> readAll(String scope) async {
    final rows = await database
        .customSelect(
          'SELECT local_id, server_id, name, status, original_name, create_uncertain '
          'FROM category_cache WHERE scope = ? ORDER BY local_id',
          variables: [Variable<String>(scope)],
        )
        .get();
    return rows
        .map(
          (r) => Category(
            id: r.read<String>('local_id'),
            name: r.read<String>('name'),
            serverId: r.data['server_id'] as String?,
            syncStatus: SyncStatus.values.byName(r.read<String>('status')),
            originalName: r.data['original_name'] as String?,
            createUncertain: r.read<int>('create_uncertain') != 0,
          ),
        )
        .toList();
  }

  @override
  Future<void> replaceAll(
    String scope,
    List<Category> records,
  ) => database.transaction(() async {
    await database.customStatement(
      'DELETE FROM category_cache WHERE scope = ?',
      [scope],
    );
    for (final record in records) {
      await database.customStatement(
        'INSERT INTO category_cache (scope, local_id, server_id, name, status, original_name, create_uncertain) '
        'VALUES (?, ?, ?, ?, ?, ?, ?)',
        [
          scope,
          record.id,
          record.serverId,
          record.name,
          record.syncStatus.name,
          record.originalName,
          record.createUncertain ? 1 : 0,
        ],
      );
    }
  });

  @override
  Future<void> close() => database.close();
}
