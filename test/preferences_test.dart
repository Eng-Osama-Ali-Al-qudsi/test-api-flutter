import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:test_api_flutter/core/localization/app_translations.dart';
import 'package:test_api_flutter/core/settings/app_preferences.dart';
import 'package:test_api_flutter/core/theme/app_theme.dart';
import 'package:test_api_flutter/main.dart';
import 'package:test_api_flutter/core/services/network_service.dart';
import 'support/memory_store.dart';
import 'support/memory_category_source.dart';

void main() {
  test('translation catalogs have identical keys', () {
    final keys = AppTranslations().keys;
    expect(keys['en_US']!.keys.toSet(), keys['ar']!.keys.toSet());
    expect(keys['ar']!['Settings'], 'الإعدادات');
    expect(AppTheme.dark().brightness, Brightness.dark);
    expect(AppTheme.light().brightness, Brightness.light);
  });
  testWidgets('guest settings change Arabic direction and dark theme', (
    tester,
  ) async {
    Get.testMode = true;
    final prefs = AppPreferences();
    await tester.pumpWidget(
      TestApiApp(
        store: MemoryStore(),
        local: MemoryCategorySource(),
        network: NetworkService(monitor: false),
        preferences: prefs,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('العربية'));
    await tester.tap(find.text('العربية'));
    await tester.idle();
    await tester.pumpAndSettle();
    expect(prefs.locale.value.languageCode, 'ar');
    expect(find.text('الإعدادات'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('الإعدادات'))),
      TextDirection.rtl,
    );
    await tester.ensureVisible(find.text('داكن'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('داكن'));
    await tester.idle();
    await tester.pumpAndSettle();
    expect(prefs.themeMode.value, ThemeMode.dark);
    expect(
      Theme.of(tester.element(find.text('الإعدادات'))).brightness,
      Brightness.dark,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    Get.reset();
    Get.testMode = false;
  });
}
