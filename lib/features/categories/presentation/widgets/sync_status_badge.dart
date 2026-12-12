import 'package:get/get.dart';
import 'package:flutter/material.dart';
import '../../../../core/enums/sync_status.dart';
import '../../domain/category.dart';

class SyncStatusBadge extends StatelessWidget {
  const SyncStatusBadge({super.key, required this.category});
  final Category category;
  @override
  Widget build(BuildContext context) {
    final (label, foreground, background, icon) = category.createUncertain
        ? (
            'Review creation'.tr,
            const Color(0xFF854A10),
            const Color(0xFFFFECD3),
            Icons.warning_amber_rounded,
          )
        : switch (category.syncStatus) {
            SyncStatus.synced => (
              'Synced'.tr,
              const Color(0xFF16623B),
              const Color(0xFFE2F4E8),
              Icons.check_circle_outline,
            ),
            SyncStatus.pendingCreate => (
              'Pending creation'.tr,
              const Color(0xFF815100),
              const Color(0xFFFFF1CC),
              Icons.schedule,
            ),
            SyncStatus.pendingUpdate => (
              'Pending update'.tr,
              const Color(0xFF194D9B),
              const Color(0xFFE4EDFF),
              Icons.edit_outlined,
            ),
            SyncStatus.pendingDelete => (
              'Pending deletion'.tr,
              const Color(0xFF9C2C35),
              const Color(0xFFFFE7E8),
              Icons.delete_outline,
            ),
          };
    return Semantics(
      label: label,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: foreground),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  color: foreground,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
