import 'package:get/get.dart';
import 'package:flutter/material.dart';

class SyncStatisticsBar extends StatelessWidget {
  const SyncStatisticsBar({
    super.key,
    required this.total,
    required this.synced,
    required this.pending,
    required this.deletions,
  });
  final int total, synced, pending, deletions;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final stats = [
      (
        'Visible'.tr,
        total,
        Icons.folder_open_outlined,
        dark ? const Color(0xFF9BBEFF) : const Color(0xFF31569A),
      ),
      (
        'Synced'.tr,
        synced,
        Icons.cloud_done_outlined,
        dark ? const Color(0xFF79D6A0) : const Color(0xFF17643C),
      ),
      (
        'Pending'.tr,
        pending,
        Icons.schedule,
        dark ? const Color(0xFFF2CA72) : const Color(0xFF825700),
      ),
      (
        'Deleting'.tr,
        deletions,
        Icons.delete_outline,
        dark ? const Color(0xFFFFABB0) : const Color(0xFF9C2C35),
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 600 ? 4 : 2;
        final width = (constraints.maxWidth - (columns - 1) * 10) / columns;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final stat in stats)
              SizedBox(
                width: width,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(17),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Icon(stat.$3, color: stat.$4, size: 23),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${stat.$2}',
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: stat.$4,
                                    ),
                              ),
                              Text(
                                stat.$1,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
