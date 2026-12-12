import 'package:get/get.dart';
import '../../features/auth/presentation/auth_page.dart';
import '../../features/categories/presentation/categories_page.dart';
import '../bindings/app_binding.dart';
import '../middleware/auth_guard_middleware.dart';
import 'app_routes.dart';

abstract final class AppPages {
  static final pages = [
    GetPage(
      name: AppRoutes.login,
      page: () => const AuthPage(isRegister: false),
      middlewares: [GuestMiddleware()],
    ),
    GetPage(
      name: AppRoutes.register,
      page: () => const AuthPage(isRegister: true),
      middlewares: [GuestMiddleware()],
    ),
    GetPage(
      name: AppRoutes.categories,
      page: () => const CategoriesPage(),
      binding: CategoryBinding(),
      middlewares: [AuthGuardMiddleware()],
    ),
  ];
}
