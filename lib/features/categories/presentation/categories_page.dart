import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/settings/settings_page.dart';
import 'package:get/get.dart';
import '../../../core/enums/sync_status.dart';
import '../../auth/presentation/auth_controller.dart';
import '../domain/category.dart';
import 'category_controller.dart';
import 'widgets/category_delete_dialog.dart';
import 'widgets/category_editor_dialog.dart';
import 'widgets/creation_review_dialog.dart';
import 'widgets/sync_statistics_bar.dart';
import 'widgets/sync_status_badge.dart';

class CategoriesPage extends GetView<CategoryController> {
  const CategoriesPage({super.key});

  Future<void> _edit(BuildContext context, [Category? category]) async {
    controller.mutationError.value = null;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          CategoryEditorDialog(controller: controller, category: category),
    );
  }

  Future<void> _delete(BuildContext context, Category category) async {
    controller.mutationError.value = null;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          CategoryDeleteDialog(category: category, controller: controller),
    );
  }

  Future<void> _review(BuildContext context, Category category) async {
    controller.mutationError.value = null;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          CreationReviewDialog(category: category, controller: controller),
    );
  }

  Future<void> _logout(BuildContext context, AuthController auth) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Sign out?'.tr),
        content: Text(
          controller.pendingCount > 0
              ? '@count pending operation(s) will remain saved for this account on this device. Sign in again to continue syncing.'
                    .trParams({'count': '${controller.pendingCount}'})
              : 'Your session will be removed. Cached data remains isolated to this account.'
                    .tr,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel'.tr),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Sign out'.tr),
          ),
        ],
      ),
    );
    if (confirmed == true) await auth.logout();
  }

  Future<void> _details(BuildContext context, Category category) =>
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Category details'.tr),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SelectableText(
                category.name,
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              SyncStatusBadge(category: category),
              const SizedBox(height: 12),
              Text(
                "${'Server ID'.tr}: ${category.serverId ?? 'Local only'.tr}",
              ),
            ],
          ),
          actions: [
            TextButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: category.name));
                if (ctx.mounted) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text('Copied'.tr)));
                }
              },
              icon: const Icon(Icons.copy),
              label: Text('Copy name'.tr),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Close'.tr),
            ),
          ],
        ),
      );

  Widget _hero(BuildContext context, String email) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(24),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF12264A), Color(0xFF244C86)],
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _HeroPill(
              icon: Icons.storage_outlined,
              label: controller.engineName,
            ),
            _HeroPill(
              icon: controller.online
                  ? Icons.cloud_done_outlined
                  : Icons.cloud_off_outlined,
              label: controller.online
                  ? 'Server reachable'.tr
                  : 'Working offline'.tr,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'Your categories'.tr,
          style: TextStyle(
            color: Colors.white,
            fontSize: 27,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          email,
          textDirection: TextDirection.ltr,
          style: const TextStyle(color: Colors.white70),
        ),
        const SizedBox(height: 12),
        Text(
          'Keep working. Changes are saved locally and synced when available.'
              .tr,
          style: TextStyle(color: Colors.white, fontSize: 13),
        ),
      ],
    ),
  );

  Widget _syncPanel(BuildContext context) {
    final syncing = controller.syncing.value;
    final issues = controller.syncIssues.toList();
    final last = controller.lastSynced.value;
    final hidden = controller.records
        .where((c) => c.syncStatus == SyncStatus.pendingDelete)
        .toList();
    return Card(
      elevation: 0,
      color: Theme.of(context).colorScheme.surface,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  syncing ? Icons.sync : Icons.cloud_sync_outlined,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        syncing ? 'Synchronizing…'.tr : 'Synchronization'.tr,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        last == null
                            ? 'No completed pull this session'.tr
                            : 'Last pull: @time'.trParams({
                                'time': MaterialLocalizations.of(
                                  context,
                                ).formatTimeOfDay(TimeOfDay.fromDateTime(last)),
                              }),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: controller.busy ? null : controller.refresh,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: Text('Sync now'.tr),
                ),
              ],
            ),
            if (syncing)
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: LinearProgressIndicator(),
              ),
            if (controller.syncMessage.value != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(controller.syncSummary),
              ),
            if (issues.isNotEmpty)
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.info_outline,
                  color: Color(0xFF815100),
                ),
                title: Text(
                  '@count sync issue(s)'.trParams({
                    'count': '${issues.length}',
                  }),
                ),
                children: [
                  for (final issue in issues)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(issue.tr),
                    ),
                ],
              ),
            if (hidden.isNotEmpty)
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: EdgeInsets.zero,
                title: Text(
                  '@count hidden pending deletion(s)'.trParams({
                    'count': '${hidden.length}',
                  }),
                ),
                children: [
                  for (final item in hidden)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(item.name),
                      subtitle: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: SyncStatusBadge(category: item),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _categoryTile(BuildContext context, Category category) => Card(
    color: Theme.of(context).colorScheme.surface,
    elevation: 0,
    margin: const EdgeInsets.only(bottom: 9),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
    ),
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.folder_outlined,
              color: Theme.of(context).colorScheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 5),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 7,
                  runSpacing: 4,
                  children: [
                    SyncStatusBadge(category: category),
                    if (category.serverId != null)
                      Text(
                        'ID ${category.serverId}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (category.createUncertain)
            IconButton(
              tooltip: 'Review creation'.tr,
              onPressed: controller.busy
                  ? null
                  : () => _review(context, category),
              icon: const Icon(
                Icons.warning_amber_rounded,
                color: Color(0xFF815100),
              ),
            )
          else
            PopupMenuButton<String>(
              enabled: !controller.busy,
              tooltip: 'Category actions'.tr,
              onSelected: (value) {
                if (value == 'edit') {
                  _edit(context, category);
                } else if (value == 'details') {
                  _details(context, category);
                } else {
                  _delete(context, category);
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'details',
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline),
                      const SizedBox(width: 10),
                      Text('Category details'.tr),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined),
                      SizedBox(width: 10),
                      Text('Edit'.tr),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline),
                      SizedBox(width: 10),
                      Text('Remove'.tr),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    final auth = Get.find<AuthController>();
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Workspace'.tr,
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          Obx(
            () => IconButton(
              tooltip: 'Sync now'.tr,
              onPressed: controller.busy ? null : controller.refresh,
              icon: const Icon(Icons.sync),
            ),
          ),
          IconButton(
            tooltip: 'Settings'.tr,
            onPressed: () => Get.to(() => const SettingsPage()),
            icon: const Icon(Icons.settings_outlined),
          ),
          Obx(
            () => IconButton(
              tooltip: 'Sign out'.tr,
              onPressed: controller.saving.value
                  ? null
                  : () => _logout(context, auth),
              icon: const Icon(Icons.logout),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880),
            child: Obx(() {
              final items = controller.filtered;
              final loading = controller.loading.value;
              final error = controller.error.value;
              return RefreshIndicator(
                onRefresh: controller.refresh,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _hero(context, auth.email),
                            const SizedBox(height: 14),
                            SyncStatisticsBar(
                              total: controller.categories.length,
                              synced: controller.syncedCount,
                              pending: controller.pendingCount,
                              deletions: controller.pendingDeleteCount,
                            ),
                            const SizedBox(height: 14),
                            _syncPanel(context),
                            const SizedBox(height: 18),
                            _CategoryFilters(controller: controller),
                            const SizedBox(height: 18),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'All categories'.tr,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ),
                                Text(
                                  '@count shown'.trParams({
                                    'count': '${items.length}',
                                  }),
                                ),
                              ],
                            ),
                            const SizedBox(height: 9),
                            if (error != null)
                              Card(
                                color: Theme.of(
                                  context,
                                ).colorScheme.errorContainer,
                                child: ListTile(
                                  title: Text('Local data unavailable'.tr),
                                  subtitle: Text(error.tr),
                                  trailing: IconButton(
                                    onPressed: controller.busy
                                        ? null
                                        : controller.refresh,
                                    icon: const Icon(Icons.refresh),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    if (loading && items.isEmpty)
                      const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.all(28),
                          child: Center(child: CircularProgressIndicator()),
                        ),
                      )
                    else if (items.isEmpty && error == null)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.all(30),
                          child: Column(
                            children: [
                              Icon(
                                Icons.folder_open_outlined,
                                size: 48,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                controller.query.value.trim().isEmpty &&
                                        controller.statusFilter.value == null
                                    ? 'No categories yet'.tr
                                    : 'No matching categories'.tr,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                controller.query.value.trim().isEmpty &&
                                        controller.statusFilter.value == null
                                    ? 'Add a category, even while offline.'.tr
                                    : 'Try a different search.'.tr,
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) =>
                                _categoryTile(context, items[index]),
                            childCount: items.length,
                          ),
                        ),
                      ),
                    const SliverToBoxAdapter(child: SizedBox(height: 24)),
                  ],
                ),
              );
            }),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 880),
              child: SizedBox(
                width: double.infinity,
                child: Obx(
                  () => FilledButton.icon(
                    onPressed: controller.busy ? null : () => _edit(context),
                    icon: const Icon(Icons.add),
                    label: Text('New category'.tr),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({required this.icon, required this.label});
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
    decoration: BoxDecoration(
      color: const Color(0xFF365680),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: Colors.white),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 12)),
      ],
    ),
  );
}

class _CategoryFilters extends StatefulWidget {
  const _CategoryFilters({required this.controller});
  final CategoryController controller;
  @override
  State<_CategoryFilters> createState() => _CategoryFiltersState();
}

class _CategoryFiltersState extends State<_CategoryFilters> {
  late final TextEditingController _search = TextEditingController(
    text: widget.controller.query.value,
  );
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    final c = widget.controller;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _search,
          onChanged: (v) => c.query.value = v,
          decoration: InputDecoration(
            hintText: 'Search categories'.tr,
            prefixIcon: const Icon(Icons.search),
            suffixIcon: Obx(
              () => c.query.value.isEmpty
                  ? const SizedBox.shrink()
                  : IconButton(
                      tooltip: 'Clear search'.tr,
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _search.clear();
                        c.query.value = '';
                      },
                    ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Obx(
          () => Wrap(
            spacing: 7,
            runSpacing: 5,
            children: [
              ChoiceChip(
                label: Text('All'.tr),
                selected: c.statusFilter.value == null,
                onSelected: (_) => c.statusFilter.value = null,
              ),
              for (final status in [
                SyncStatus.synced,
                SyncStatus.pendingCreate,
                SyncStatus.pendingUpdate,
              ])
                ChoiceChip(
                  label: Text(switch (status) {
                    SyncStatus.synced => 'Synced'.tr,
                    SyncStatus.pendingCreate => 'Pending creation'.tr,
                    SyncStatus.pendingUpdate => 'Pending update'.tr,
                    SyncStatus.pendingDelete => 'Pending deletion'.tr,
                  }),
                  selected: c.statusFilter.value == status,
                  onSelected: (_) => c.statusFilter.value = status,
                ),
            ],
          ),
        ),
        Obx(
          () => Row(
            children: [
              Expanded(
                child: TextButton.icon(
                  onPressed: () => c.descending.toggle(),
                  icon: const Icon(Icons.sort_by_alpha),
                  label: Text(
                    c.descending.value ? 'Name Z–A'.tr : 'Name A–Z'.tr,
                  ),
                ),
              ),
              TextButton(
                onPressed: () {
                  _search.clear();
                  c.resetFilters();
                },
                child: Text('Reset filters'.tr),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
