import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:test_api_flutter/core/constants/api_config.dart';
import 'package:test_api_flutter/core/services/network_service.dart';
import 'package:test_api_flutter/features/categories/data/offline_category_repository.dart';
import 'package:test_api_flutter/features/categories/presentation/category_controller.dart';
import 'support/memory_category_source.dart';
import 'support/memory_store.dart';
import 'support/mock_adapter.dart';
import 'offline_repository_test.dart' show FakeRemote;

class FakeConnectivity implements Connectivity {
  List<ConnectivityResult> results = [ConnectivityResult.wifi];
  final changes = StreamController<List<ConnectivityResult>>.broadcast();
  @override
  Future<List<ConnectivityResult>> checkConnectivity() async => results;
  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged => changes.stream;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('HEAD probe checks configured host; Wi-Fi alone is not online', () async {
    final connectivity = FakeConnectivity();
    var code = 503;
    final probe = Dio(
      BaseOptions(baseUrl: ApiConfig.baseUrl, validateStatus: (_) => true),
    );
    final adapter = MockAdapter((request) {
      expect(request.method, 'HEAD');
      expect(request.uri.host, Uri.parse(ApiConfig.baseUrl).host);
      expect(request.path, ApiConfig.healthPath);
      expect(request.headers['Authorization'], isNull);
      return jsonResponse(null, code);
    });
    probe.httpClientAdapter = adapter;
    final service = NetworkService(connectivity: connectivity, probe: probe);
    try {
      expect(await service.check(), false);
      expect(service.hasNetwork.value, true);
      code =
          405; // A real response from the server, even if HEAD is not allowed.
      expect(await service.check(), true);
      connectivity.results = [ConnectivityResult.none];
      expect(await service.check(), false);
      expect(adapter.requests.length, 2);
    } finally {
      service.onClose();
      await connectivity.changes.close();
    }
  });

  test('GetX ever triggers synchronization when network returns', () async {
    Get.testMode = true;
    final network = Get.put(NetworkService(monitor: false));
    final store = MemoryStore();
    await store.save(accessToken: 'token', userEmail: 'test@example.com');
    final remote = FakeRemote();
    final repo = OfflineCategoryRepository(
      MemoryCategorySource(),
      remote,
      store,
      isOnline: () => network.isOnline.value,
    );
    await repo.create('Offline draft');
    final controller = Get.put(CategoryController(repo, network: network));
    try {
      for (var i = 0; i < 50 && controller.loading.value; i++) {
        await Future<void>.delayed(Duration.zero);
      }
      expect(controller.pendingCount, 1);
      network.isOnline.value = true;
      for (
        var i = 0;
        i < 100 && (controller.pendingCount != 0 || controller.syncing.value);
        i++
      ) {
        await Future<void>.delayed(Duration.zero);
      }
      expect(controller.pendingCount, 0);
      expect(controller.syncedCount, 1);
      expect(remote.calls, ['POST', 'GET']);
    } finally {
      Get.reset();
      Get.testMode = false;
    }
  });
}
