import 'package:get/get.dart';
import '../../core/settings/app_preferences.dart';
import '../../core/network/dio_client.dart';
import '../../core/services/network_service.dart';
import '../../core/services/token_storage_service.dart';
import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/domain/auth_repository_contract.dart';
import '../../features/auth/presentation/auth_controller.dart';
import '../../features/categories/data/datasources/category_local_source.dart';
import '../../features/categories/data/datasources/category_remote_source.dart';
import '../../features/categories/data/offline_category_repository.dart';
import '../../features/categories/domain/category_repository_contract.dart';
import '../../features/categories/presentation/category_controller.dart';
import '../routes/app_routes.dart';

class AppBinding extends Bindings {
  AppBinding(this.store, this.local, this.network, this.preferences);
  final AppPreferences preferences;
  final SessionStore store;
  final CategoryLocalSource local;
  final NetworkService network;
  @override
  void dependencies() {
    Get.put<AppPreferences>(preferences, permanent: true);
    Get.put<SessionStore>(store, permanent: true);
    Get.put<CategoryLocalSource>(local, permanent: true);
    Get.put<NetworkService>(network, permanent: true);
    final client = Get.put(
      DioClient(
        store: store,
        onExpired: () {
          Get.offAllNamed(AppRoutes.login);
        },
      ),
      permanent: true,
    );
    Get.put<AuthRepositoryContract>(
      AuthRepository(client.dio),
      permanent: true,
    );
    Get.put(
      AuthController(Get.find<AuthRepositoryContract>(), store),
      permanent: true,
    );
    final repository = OfflineCategoryRepository(
      local,
      DioCategoryRemoteSource(client.dio, expectedEmail: () => store.userEmail),
      store,
      isOnline: () => network.isOnline.value,
    );
    Get.put<OfflineCategoryRepositoryContract>(repository, permanent: true);
    Get.put<CategoryRepositoryContract>(repository, permanent: true);
  }
}

class CategoryBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(
    () => CategoryController(
      Get.find<OfflineCategoryRepositoryContract>(),
      network: Get.find<NetworkService>(),
    ),
  );
}
