import 'package:flutter/material.dart';
import 'package:kawula_pos/features/offline/domain/services/offline_network_status_controller.dart';

class InternetRequiredNotice extends StatelessWidget {
  const InternetRequiredNotice({
    super.key,
    required this.status,
    required this.onRefresh,
  });

  final OfflineNetworkStatus status;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off_outlined, size: 48),
          const SizedBox(height: 16),
          Text(
            status == OfflineNetworkStatus.checking
                ? 'Memverifikasi koneksi dan sesi...'
                : 'Halaman ini memerlukan koneksi internet.',
            style: Theme.of(context).textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Coba lagi'),
          ),
        ],
      ),
    ),
  );
}
