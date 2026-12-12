import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../domain/category.dart';
import '../category_controller.dart';

class CategoryEditorDialog extends StatefulWidget {
  const CategoryEditorDialog({
    super.key,
    this.category,
    required this.controller,
  });
  final Category? category;
  final CategoryController controller;
  @override
  State<CategoryEditorDialog> createState() => _CategoryEditorDialogState();
}

class _CategoryEditorDialogState extends State<CategoryEditorDialog> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _input = TextEditingController(
    text: widget.category?.name ?? '',
  );
  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return Obx(() {
      final busy = controller.saving.value || controller.syncing.value;
      return PopScope(
        canPop: !controller.saving.value,
        child: AlertDialog(
          title: Text(
            widget.category == null ? 'New category'.tr : 'Edit category'.tr,
          ),
          content: SingleChildScrollView(
            child: Form(
              key: _form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: _input,
                    autofocus: true,
                    enabled: !busy,
                    textInputAction: TextInputAction.done,
                    maxLength: 100,
                    decoration: InputDecoration(
                      labelText: 'Category name'.tr,
                      prefixIcon: Icon(Icons.label_outline),
                    ),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Enter a category name.'.tr
                        : v.trim().length > 100
                        ? 'Category name must not exceed 100 characters.'.tr
                        : null,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Saved on this device first, then synced when the server is available.'
                        .tr,
                  ),
                  if (controller.mutationError.value != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      controller.mutationError.value!.tr,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: controller.saving.value
                  ? null
                  : () => Navigator.of(context).pop(),
              child: Text('Cancel'.tr),
            ),
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      if (!_form.currentState!.validate()) return;
                      final category = widget.category;
                      final ok = category == null
                          ? await controller.create(_input.text)
                          : await controller.updateCategory(
                              category.id,
                              _input.text,
                            );
                      if (ok && context.mounted) Navigator.of(context).pop();
                    },
              child: Text(
                controller.saving.value ? 'Saving…'.tr : 'Save locally'.tr,
              ),
            ),
          ],
        ),
      );
    });
  }
}
