import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../domain/category.dart';
import '../category_controller.dart';

/// A POST without an authoritative returned ID cannot safely be auto-replayed.
/// Explicit user reconciliation is preferable to guessing based on a name.
class CreationReviewDialog extends StatefulWidget {
  const CreationReviewDialog({
    super.key,
    required this.category,
    required this.controller,
  });
  final Category category;
  final CategoryController controller;
  @override
  State<CreationReviewDialog> createState() => _CreationReviewDialogState();
}

class _CreationReviewDialogState extends State<CreationReviewDialog> {
  String? _serverId;
  bool _confirmed = false;
  bool _retryConfirmed = false;
  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return Obx(() {
      final busy = c.saving.value || c.syncing.value;
      final candidates = c.confirmedRecords;
      final selection = candidates.any((r) => r.serverId == _serverId)
          ? _serverId
          : null;
      return AlertDialog(
        title: Text('Review pending creation'.tr),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '“@name” may already exist on the server. Automatic retries are blocked to prevent duplicate records.'
                      .trParams({'name': widget.category.name}),
                ),
                const SizedBox(height: 12),
                Text(
                  'If it was created, select the exact server record after verifying its identity.'
                      .tr,
                ),
                const SizedBox(height: 10),
                DropdownButton<String>(
                  isExpanded: true,
                  value: selection,
                  hint: Text('Choose verified server record'.tr),
                  items: candidates
                      .map(
                        (r) => DropdownMenuItem(
                          value: r.serverId!,
                          child: Text(
                            '${r.name} • ID ${r.serverId}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: busy
                      ? null
                      : (v) => setState(() {
                          _serverId = v;
                          _confirmed = false;
                        }),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _confirmed,
                  title: Text('I verified this is the same server record.'.tr),
                  onChanged: busy || selection == null
                      ? null
                      : (v) => setState(() => _confirmed = v ?? false),
                ),
                FilledButton(
                  onPressed: busy || !_confirmed || selection == null
                      ? null
                      : () async {
                          if (await c.linkCreate(
                                widget.category.id,
                                selection,
                              ) &&
                              context.mounted) {
                            Navigator.of(context).pop();
                          }
                        },
                  child: Text('Link existing server record'.tr),
                ),
                const Divider(height: 28),
                Text(
                  'Only retry if you checked the server and confirmed the original POST did not create a record.'
                      .tr,
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _retryConfirmed,
                  title: Text('I confirmed no server record was created.'.tr),
                  onChanged: busy
                      ? null
                      : (v) => setState(() => _retryConfirmed = v ?? false),
                ),
                OutlinedButton(
                  onPressed: busy || !_retryConfirmed
                      ? null
                      : () async {
                          if (await c.retryCreate(widget.category.id) &&
                              context.mounted) {
                            Navigator.of(context).pop();
                          }
                        },
                  child: Text('Requeue creation'.tr),
                ),
                if (c.mutationError.value != null)
                  Text(
                    c.mutationError.value!.tr,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: c.saving.value
                ? null
                : () => Navigator.of(context).pop(),
            child: Text('Close'.tr),
          ),
        ],
      );
    });
  }
}
