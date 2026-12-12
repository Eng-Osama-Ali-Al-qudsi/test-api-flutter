import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

/// Drift owns the SQLite connection, transactions and schema version. This
/// small SQL schema is handwritten intentionally: no generated files required.
class AppDatabase extends GeneratedDatabase {
  AppDatabase(super.executor);
  AppDatabase.open()
    : super(
        driftDatabase(
          name: 'category_workspace_v1',
          web: DriftWebOptions(
            sqlite3Wasm: Uri.parse('sqlite3.wasm'),
            driftWorker: Uri.parse('drift_worker.js'),
          ),
        ),
      );

  @override
  int get schemaVersion => 1;
  @override
  Iterable<TableInfo<Table, dynamic>> get allTables => const [];
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => const [];
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (_) async {
      await customStatement('''
        CREATE TABLE category_cache (
          scope TEXT NOT NULL,
          local_id TEXT NOT NULL,
          server_id TEXT,
          name TEXT NOT NULL CHECK (length(trim(name)) > 0),
          status TEXT NOT NULL CHECK (status IN ('synced', 'pendingCreate', 'pendingUpdate', 'pendingDelete')),
          original_name TEXT,
          create_uncertain INTEGER NOT NULL DEFAULT 0 CHECK (create_uncertain IN (0, 1)),
          PRIMARY KEY (scope, local_id),
          UNIQUE (scope, server_id),
          CHECK ((status = 'pendingCreate' AND server_id IS NULL) OR
                 (status <> 'pendingCreate' AND server_id IS NOT NULL)),
          CHECK (create_uncertain = 0 OR status = 'pendingCreate')
        )
      ''');
    },
  );
}
