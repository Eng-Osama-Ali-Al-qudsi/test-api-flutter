import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

/// Local appearance preferences, independent of authentication and category data.
class AppPreferences extends GetxController {
  AppPreferences([this._storage]) {
    final language = _storage?.read<dynamic>('ui_language');
    locale.value = language == 'ar'
        ? const Locale('ar')
        : const Locale('en', 'US');
    final saved = _storage?.read<dynamic>('ui_theme');
    themeMode.value = ThemeMode.values.firstWhere(
      (m) => m.name == saved,
      orElse: () => ThemeMode.system,
    );
  }
  final GetStorage? _storage;
  final locale = const Locale('en', 'US').obs;
  final themeMode = ThemeMode.system.obs;

  Future<void> setLanguage(String code) async {
    final next = code == 'ar' ? const Locale('ar') : const Locale('en', 'US');
    locale.value = next;
    Get.locale = next;
    Get.appUpdate();
    await _storage?.write('ui_language', next.languageCode);
  }

  Future<void> setTheme(ThemeMode mode) async {
    themeMode.value = mode;
    Get.changeThemeMode(mode);
    await _storage?.write('ui_theme', mode.name);
  }
}
