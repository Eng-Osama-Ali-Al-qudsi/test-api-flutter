import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../services/network_service.dart';

class GlobalConnectionBanner extends StatelessWidget {
  const GlobalConnectionBanner({super.key, required this.network});
  final NetworkService network;
  @override
  Widget build(BuildContext context) => Obx(() {
    if (network.isOnline.value) return const SizedBox.shrink();
    final checking = network.isChecking.value;
    final connected = network.hasNetwork.value;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = dark ? const Color(0xFFFFD998) : const Color(0xFF644100);
    return Material(
      color: dark ? const Color(0xFF49351A) : const Color(0xFFFFF3D9),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            children: [
              Icon(
                checking ? Icons.sync : Icons.cloud_off_outlined,
                color: ink,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  checking
                      ? 'Checking server connection…'.tr
                      : connected
                      ? 'No server connection'.tr
                      : 'No network'.tr,
                  style: TextStyle(
                    color: ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (!checking)
                TextButton(onPressed: network.check, child: Text('Retry'.tr)),
            ],
          ),
        ),
      ),
    );
  });
}
