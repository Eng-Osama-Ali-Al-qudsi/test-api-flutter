import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/enums/sync_status.dart';
import '../../domain/category.dart';
import '../category_controller.dart';

class CategoryDeleteDialog extends StatelessWidget {
  const CategoryDeleteDialog({
    super.key,
    required this.category,
    required this.controller,
  });
  final Category category;
  final CategoryController controller;

  @override
  Widget build(BuildContext context) => Obx(() {
    final busy = controller.saving.value || controller.syncing.value;
    final pendingCreate = category.syncStatus == SyncStatus.pendingCreate;
    final canRemove = category.syncStatus != SyncStatus.pendingUpdate;
    return PopScope(
      canPop: !controller.saving.value,
      child: AlertDialog(
        title: Text('Remove category'.tr),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Choose how to remove “@name”.'.trParams({
                  'name': category.name,
                }),
              ),
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: busy || !canRemove
                    ? null
                    : () async {
                        final success = await controller.removeLocal(
                          category.id,
                        );
                        if (success && context.mounted) {
                          Navigator.of(context).pop();
                        }
                      },
                icon: const Icon(Icons.phone_android),
                label: Text('Remove from this device only'.tr),
              ),
              Text(
                pendingCreate
                    ? 'Discards the unsent local draft. Nothing is deleted on the server.'
                          .tr
                    : canRemove
                    ? 'The server copy remains. A future sync can download it again.'
                          .tr
                    : 'Sync the pending edit before removing the local copy.'
                          .tr,
              ),
              const SizedBox(height: 20),
              Text(
                'Permanent removal affects the shared server. Continue only for your own test records.'
                    .tr,
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: busy
                    ? null
                    : () async {
                        final success = await controller.delete(category.id);
                        if (success && context.mounted) {
                          Navigator.of(context).pop();
                        }
                      },
                style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.error,
                ),
                icon: const Icon(Icons.delete_forever_outlined),
                label: Text('Delete permanently'.tr),
              ),
              Text(
                pendingCreate
                    ? 'Cancels the unsent creation.'.tr
                    : 'Hides the category now and sends DELETE to the server when available.'
                          .tr,
              ),
              if (controller.mutationError.value != null) ...[
                const SizedBox(height: 12),
                Text(
                  controller.mutationError.value!.tr,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: controller.saving.value
                ? null
                : () => Navigator.of(context).pop(),
            child: Text('Cancel'.tr),
          ),
        ],
      ),
    );
  });
}
