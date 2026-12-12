import 'package:get/get.dart';
import '../../../app/routes/app_routes.dart';
import '../../../core/errors/api_error_handler.dart';
import '../../../core/services/token_storage_service.dart';
import '../domain/auth_repository_contract.dart';

class AuthController extends GetxController {
  AuthController(this._repository, this._store);
  final AuthRepositoryContract _repository;
  final SessionStore _store;
  final busy = false.obs;
  final error = RxnString();
  String get email => _store.userEmail ?? '';

  Future<void> login(String email, String password) async {
    if (busy.value) return;
    busy.value = true;
    error.value = null;
    try {
      final session = await _repository.login(email.trim(), password);
      await _store.save(
        accessToken: session.accessToken,
        refreshToken: session.refreshToken,
        userEmail: session.email,
      );
      Get.offAllNamed(AppRoutes.categories);
    } catch (e) {
      error.value = ApiErrorHandler.parse(e).message;
    } finally {
      busy.value = false;
    }
  }

  Future<void> register(String email, String password) async {
    if (busy.value) return;
    busy.value = true;
    error.value = null;
    try {
      await _repository.register(email.trim(), password);
      Get.offAllNamed(AppRoutes.login);
      Get.snackbar(
        'Account created'.tr,
        'You can now sign in.'.tr,
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      error.value = ApiErrorHandler.parse(e).message;
    } finally {
      busy.value = false;
    }
  }

  void clearError() => error.value = null;
  Future<void> logout() async {
    if (busy.value) return;
    busy.value = true;
    try {
      await _store.clear();
      Get.offAllNamed(AppRoutes.login);
    } catch (e) {
      Get.snackbar('Sign out failed'.tr, ApiErrorHandler.parse(e).message.tr);
    } finally {
      busy.value = false;
    }
  }
}
