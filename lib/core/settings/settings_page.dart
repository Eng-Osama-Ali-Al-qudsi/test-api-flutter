import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../constants/api_config.dart';
import '../services/network_service.dart';
import '../../features/categories/data/datasources/category_local_source.dart';
import 'app_preferences.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    final prefs = Get.find<AppPreferences>();
    final network = Get.find<NetworkService>();
    final local = Get.find<CategoryLocalSource>();
    return Scaffold(
      appBar: AppBar(title: Text('Settings'.tr)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Obx(
                      () => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Language'.tr,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 10,
                            children: [
                              ChoiceChip(
                                label: const Text('العربية'),
                                selected:
                                    prefs.locale.value.languageCode == 'ar',
                                onSelected: (_) => prefs.setLanguage('ar'),
                              ),
                              ChoiceChip(
                                label: const Text('English'),
                                selected:
                                    prefs.locale.value.languageCode == 'en',
                                onSelected: (_) => prefs.setLanguage('en'),
                              ),
                            ],
                          ),
                          const Divider(height: 28),
                          Text(
                            'Appearance'.tr,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              for (final mode in ThemeMode.values)
                                ChoiceChip(
                                  avatar: Icon(switch (mode) {
                                    ThemeMode.system =>
                                      Icons.settings_brightness,
                                    ThemeMode.light =>
                                      Icons.light_mode_outlined,
                                    ThemeMode.dark => Icons.dark_mode_outlined,
                                  }),
                                  label: Text(switch (mode) {
                                    ThemeMode.system => 'System'.tr,
                                    ThemeMode.light => 'Light'.tr,
                                    ThemeMode.dark => 'Dark'.tr,
                                  }),
                                  selected: prefs.themeMode.value == mode,
                                  onSelected: (_) => prefs.setTheme(mode),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Language and theme are saved on this device.'.tr,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Connection diagnostics'.tr,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.storage_outlined),
                          title: Text('Storage engine'.tr),
                          subtitle: Text(local.engineName),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.dns_outlined),
                          title: Text('Server address'.tr),
                          subtitle: const SelectableText(
                            ApiConfig.baseUrl,
                            textDirection: TextDirection.ltr,
                          ),
                        ),
                        Obx(
                          () => ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              network.isOnline.value
                                  ? Icons.cloud_done_outlined
                                  : Icons.cloud_off_outlined,
                            ),
                            title: Text('Connection status'.tr),
                            subtitle: Text(
                              network.isChecking.value
                                  ? 'Checking server connection…'.tr
                                  : network.isOnline.value
                                  ? 'Server reachable'.tr
                                  : network.hasNetwork.value
                                  ? 'No server connection'.tr
                                  : 'No network'.tr,
                            ),
                          ),
                        ),
                        Obx(
                          () => OutlinedButton.icon(
                            onPressed: network.isChecking.value
                                ? null
                                : network.check,
                            icon: const Icon(Icons.refresh),
                            label: Text('Check connection'.tr),
                          ),
                        ),
                        if (ApiConfig.baseUrl.startsWith('http://'))
                          Text(
                            'HTTP is not encrypted. Use a disposable test account only.'
                                .tr,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.info_outline),
                    title: Text('About'.tr),
                    subtitle: Text(
                      '${'Category Workspace'.tr}\n${'Version'.tr}: 3.0.0\nFlutter · GetX · Dio · Drift · Hive\n${'Server messages may appear in their original language.'.tr}',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
