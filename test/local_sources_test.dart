import 'dart:io';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:test_api_flutter/core/database/app_database.dart';
import 'package:test_api_flutter/core/enums/sync_status.dart';
import 'package:test_api_flutter/features/categories/data/datasources/category_drift_source.dart';
import 'package:test_api_flutter/features/categories/data/datasources/category_hive_source.dart';
import 'package:test_api_flutter/features/categories/data/datasources/category_local_source.dart';
import 'package:test_api_flutter/features/categories/domain/category.dart';

const records = [
  Category(
    id: 'local:1',
    name: 'New',
    syncStatus: SyncStatus.pendingCreate,
    createUncertain: true,
  ),
  Category(
    id: 'server:2',
    name: 'Edited',
    serverId: '2',
    syncStatus: SyncStatus.pendingUpdate,
    originalName: 'Old',
  ),
  Category(
    id: 'server:3',
    name: 'Delete',
    serverId: '3',
    syncStatus: SyncStatus.pendingDelete,
    originalName: 'Delete',
  ),
];

Future<void> parity(CategoryLocalSource source) async {
  await source.replaceAll('account-a', records);
  await source.replaceAll('account-b', [
    const Category(id: 'b', name: 'Other', serverId: 'b'),
  ]);
  final result = await source.readAll('account-a');
  expect(
    result.map((c) => c.toLocalJson()),
    unorderedEquals(records.map((c) => c.toLocalJson())),
  );
  expect((await source.readAll('account-b')).single.name, 'Other');
  await source.replaceAll('account-a', []);
  expect(await source.readAll('account-a'), isEmpty);
  expect((await source.readAll('account-b')).single.name, 'Other');
}

void main() {
  test('Drift SQLite parity and durable reopen', () async {
    final dir = await Directory.systemTemp.createTemp('week7_drift_');
    final file = File('${dir.path}/categories.sqlite');
    var source = CategoryDriftSource(AppDatabase(NativeDatabase(file)));
    try {
      await parity(source);
      await source.replaceAll('account-a', records);
      await source.close();
      source = CategoryDriftSource(AppDatabase(NativeDatabase(file)));
      expect(
        (await source.readAll('account-a')).map((c) => c.toLocalJson()),
        unorderedEquals(records.map((c) => c.toLocalJson())),
      );
    } finally {
      await source.close();
      await dir.delete(recursive: true);
    }
  });

  test('Hive parity and durable reopen', () async {
    final dir = await Directory.systemTemp.createTemp('week7_hive_');
    Hive.init(dir.path);
    var source = CategoryHiveSource(
      await Hive.openBox<String>('categories_test'),
    );
    try {
      await parity(source);
      await source.replaceAll('account-a', records);
      await source.close();
      source = CategoryHiveSource(
        await Hive.openBox<String>('categories_test'),
      );
      expect(
        (await source.readAll('account-a')).map((c) => c.toLocalJson()),
        unorderedEquals(records.map((c) => c.toLocalJson())),
      );
    } finally {
      await source.close();
      await dir.delete(recursive: true);
    }
  });
}
