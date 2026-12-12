import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:test_api_flutter/main.dart';
import 'support/memory_store.dart';
import 'support/memory_category_source.dart';
import 'package:test_api_flutter/core/services/network_service.dart';

void main() {
  testWidgets('guest sees login and validation, and can open register', (
    tester,
  ) async {
    Get.testMode = true;
    await tester.pumpWidget(
      TestApiApp(
        store: MemoryStore(),
        local: MemoryCategorySource(),
        network: NetworkService(monitor: false),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Welcome back.'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    await tester.ensureVisible(find.text('New here? Create an account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New here? Create an account'));
    await tester.pumpAndSettle();
    expect(find.text('Create your account'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    Get.reset();
    Get.testMode = false;
  });
}
