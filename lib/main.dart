import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/localization/app_translations.dart';
import 'core/settings/app_preferences.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'app/bindings/app_binding.dart';
import 'app/routes/app_pages.dart';
import 'app/routes/app_routes.dart';
import 'core/database/app_database.dart';
import 'core/services/network_service.dart';
import 'core/services/token_storage_service.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/global_connection_banner.dart';
import 'features/categories/data/datasources/category_drift_source.dart';
import 'features/categories/data/datasources/category_hive_source.dart';
import 'features/categories/data/datasources/category_local_source.dart';

// Change only this line, then fully restart the application.
// Each engine has an independent cache/outbox; sync before switching.
const bool useHiveStorage = false;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  CategoryLocalSource? local;
  try {
    await GetStorage.init();
    if (useHiveStorage) {
      await Hive.initFlutter();
      local = CategoryHiveSource(
        await Hive.openBox<String>('category_workspace_v1'),
      );
    } else {
      local = CategoryDriftSource(AppDatabase.open());
    }
    // Verify the actual database can open before displaying authenticated UI.
    await local.readAll('__startup_probe__');
    runApp(
      TestApiApp(
        store: TokenStorageService(GetStorage()),
        local: local,
        network: NetworkService(),
        preferences: AppPreferences(GetStorage()),
      ),
    );
  } catch (_) {
    try {
      await local?.close();
    } catch (_) {
      /* Preserve startup error UI. */
    }
    runApp(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.storage, size: 56),
                  const SizedBox(height: 16),
                  const Text(
                    'Local storage could not be opened.',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Check storage access. On Web, Drift requires its matching WASM and worker files. No local data has been intentionally erased.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  FilledButton(onPressed: main, child: const Text('Try again')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class TestApiApp extends StatelessWidget {
  TestApiApp({
    super.key,
    required this.store,
    required this.local,
    required this.network,
    AppPreferences? preferences,
  }) : preferences = preferences ?? AppPreferences();
  final SessionStore store;
  final CategoryLocalSource local;
  final NetworkService network;
  final AppPreferences preferences;

  @override
  Widget build(BuildContext context) {
    final prefs = preferences;
    return GetMaterialApp(
      title: 'Category Workspace',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: prefs.themeMode.value,
      translations: AppTranslations(),
      locale: prefs.locale.value,
      fallbackLocale: const Locale('en', 'US'),
      supportedLocales: const [Locale('en', 'US'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      initialBinding: AppBinding(store, local, network, prefs),
      initialRoute: store.hasSession ? AppRoutes.categories : AppRoutes.login,
      getPages: AppPages.pages,
      builder: (context, child) => Column(
        children: [
          GlobalConnectionBanner(network: network),
          Expanded(child: child ?? const SizedBox.shrink()),
        ],
      ),
    );
  }
}
