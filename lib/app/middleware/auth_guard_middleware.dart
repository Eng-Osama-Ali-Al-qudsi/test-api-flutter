import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/services/token_storage_service.dart';
import '../routes/app_routes.dart';

class AuthGuardMiddleware extends GetMiddleware {
  @override
  RouteSettings? redirect(String? route) => Get.find<SessionStore>().hasSession
      ? null
      : const RouteSettings(name: AppRoutes.login);
}

class GuestMiddleware extends GetMiddleware {
  @override
  RouteSettings? redirect(String? route) => Get.find<SessionStore>().hasSession
      ? const RouteSettings(name: AppRoutes.categories)
      : null;
}
