import 'package:flutter/material.dart';
import 'package:kawula_pos/features/offline/domain/services/offline_network_status_controller.dart';
import 'package:kawula_pos/features/offline/domain/services/offline_sales_mode_controller.dart';
import 'package:kawula_pos/features/offline/presentation/widgets/force_offline_warning_dialog.dart';
import 'package:kawula_pos/framework/core/network/network_error_handler.dart';
import 'package:kawula_pos/theme/app_colors.dart';

class CatalogOfflineQueueButton extends StatelessWidget {
  const CatalogOfflineQueueButton({
    super.key,
    required this.queueCount,
    required this.onOpenQueue,
  });

  final Future<int> queueCount;
  final VoidCallback onOpenQueue;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<int>(
      future: queueCount,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return IconButton(
            tooltip: userFacingErrorMessage(snapshot.error!),
            onPressed: onOpenQueue,
            icon: Icon(
              Icons.sync_problem_rounded,
              color: Theme.of(context).colorScheme.error,
            ),
          );
        }
        final count = snapshot.data ?? 0;
        return Padding(
          padding: const EdgeInsets.only(right: 8),
          child: IconButton(
            tooltip: 'Antrean transaksi offline',
            onPressed: onOpenQueue,
            icon: Badge(
              isLabelVisible: count > 0,
              label: Text('$count'),
              child: const Icon(Icons.sync_alt_outlined),
            ),
          ),
        );
      },
    );
  }
}

class CatalogOfflineStatusBanner extends StatelessWidget {
  const CatalogOfflineStatusBanner({
    super.key,
    required this.status,
    required this.salesModeController,
    required this.queueCount,
    required this.autoCloseSettingsError,
    required this.onOpenQueue,
    required this.buildAutoCloseWarning,
    this.showStatusAndMode = true,
    this.showQueueInfo = true,
  });

  final OfflineNetworkStatus status;
  final OfflineSalesModeController salesModeController;
  final Future<int> queueCount;
  final String? autoCloseSettingsError;
  final VoidCallback onOpenQueue;
  final Widget? Function(BuildContext context, int queueCount)
  buildAutoCloseWarning;
  final bool showStatusAndMode;
  final bool showQueueInfo;

  @override
  Widget build(BuildContext context) => FutureBuilder<int>(
    future: queueCount,
    builder: (context, queueSnapshot) => StreamBuilder<OfflineSalesMode>(
      stream: salesModeController.modeChanges,
      initialData: salesModeController.mode,
      builder: (context, modeSnapshot) {
        final isOffline = status == OfflineNetworkStatus.offline;
        final isChecking = status == OfflineNetworkStatus.checking;
        final isForceOffline =
            (modeSnapshot.data ?? salesModeController.mode) ==
            OfflineSalesMode.forceOffline;
        final color = isOffline
            ? const Color(0xFFFBF2D6)
            : isChecking
            ? Theme.of(context).colorScheme.surfaceContainerHighest
            : isForceOffline
            ? const Color(0xFFEAF2FF)
            : const Color(0xFFE8F7F0);
        final accentColor = isOffline
            ? AppColors.warning
            : isChecking
            ? Theme.of(context).colorScheme.primary
            : isForceOffline
            ? AppColors.primary
            : AppColors.success;
        final networkLabel = switch (status) {
          OfflineNetworkStatus.online => 'Online',
          OfflineNetworkStatus.offline => 'Offline',
          OfflineNetworkStatus.checking => 'Memeriksa koneksi',
        };
        final modeDescription = switch ((status, isForceOffline)) {
          (OfflineNetworkStatus.online, false) =>
            'Transaksi diproses saat online.',
          (OfflineNetworkStatus.online, true) =>
            'Transaksi baru tersimpan di perangkat. Sinkronisasi manual '
                'tetap diperbolehkan.',
          (OfflineNetworkStatus.offline, false) =>
            'Transaksi menunggu dikirim.',
          (OfflineNetworkStatus.offline, true) =>
            'Penjualan disimpan perangkat dan masuk antrean.',
          (OfflineNetworkStatus.checking, false) =>
            'Otomatis mengikuti koneksi.',
          (OfflineNetworkStatus.checking, true) =>
            'Transaksi baru disimpan perangkat. Sinkronisasi manual '
                'tetap diperbolehkan.',
        };
        final count = queueSnapshot.data ?? 0;

        return Column(
          children: [
            if (showStatusAndMode)
              Container(
                key: const ValueKey('catalog-sales-status-banner'),
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: accentColor.withValues(alpha: 0.35),
                  ),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final connectionInfo = _buildConnectionInfo(
                      context,
                      networkLabel: networkLabel,
                      accentColor: accentColor,
                    );
                    final salesModeControl = _buildSalesModeControl(
                      context,
                      isForceOffline: isForceOffline,
                      description: modeDescription,
                    );

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (constraints.maxWidth < 540) ...[
                          connectionInfo,
                          const SizedBox(height: 12),
                          salesModeControl,
                        ] else
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: connectionInfo),
                              const SizedBox(width: 20),
                              SizedBox(width: 280, child: salesModeControl),
                            ],
                          ),
                        if (showQueueInfo) ...[
                          if (queueSnapshot.hasError) ...[
                            const Divider(height: 24),
                            Text(
                              'Antrean gagal dibaca: ${queueSnapshot.error}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ] else if (count > 0) ...[
                            const Divider(height: 24),
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                Text(
                                  '$count transaksi Menunggu dikirim.',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                TextButton(
                                  onPressed: onOpenQueue,
                                  child: const Text('Sinkronkan'),
                                ),
                              ],
                            ),
                          ] else if (status == OfflineNetworkStatus.online) ...[
                            const Divider(height: 24),
                            Text(
                              'Antrean dapat disinkronkan setelah PIN dipastikan.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ],
                      ],
                    );
                  },
                ),
              ),
            if (!showStatusAndMode &&
                showQueueInfo &&
                (queueSnapshot.hasError ||
                    count > 0 ||
                    autoCloseSettingsError != null))
              Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: queueSnapshot.hasError
                    ? Text(
                        'Antrean gagal dibaca: ${queueSnapshot.error}',
                        style: Theme.of(context).textTheme.bodySmall,
                      )
                    : Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Text(
                            '$count transaksi Menunggu dikirim.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          TextButton(
                            onPressed: onOpenQueue,
                            child: const Text('Sinkronkan'),
                          ),
                        ],
                      ),
              ),
            if (!queueSnapshot.hasError) ?buildAutoCloseWarning(context, count),
            if (count > 0 && autoCloseSettingsError != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Text(
                  'Pengaturan auto-close belum dapat dipastikan: '
                  '${userFacingErrorMessage(autoCloseSettingsError!)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
          ],
        );
      },
    ),
  );

  Widget _buildConnectionInfo(
    BuildContext context, {
    required String networkLabel,
    required Color accentColor,
  }) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(switch (status) {
        OfflineNetworkStatus.online => Icons.cloud_done_rounded,
        OfflineNetworkStatus.offline => Icons.cloud_off_rounded,
        OfflineNetworkStatus.checking => Icons.sync,
      }, color: accentColor),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Koneksi internet',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            Text(
              networkLabel,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: accentColor),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _buildSalesModeControl(
    BuildContext context, {
    required bool isForceOffline,
    required String description,
  }) => _SalesModeControl(
    salesModeController: salesModeController,
    isForceOffline: isForceOffline,
    description: description,
  );
}

class _SalesModeControl extends StatefulWidget {
  const _SalesModeControl({
    required this.salesModeController,
    required this.isForceOffline,
    required this.description,
  });

  final OfflineSalesModeController salesModeController;
  final bool isForceOffline;
  final String description;

  @override
  State<_SalesModeControl> createState() => _SalesModeControlState();
}

class _SalesModeControlState extends State<_SalesModeControl> {
  bool _isShowingForceOfflineWarning = false;

  Future<void> _onModeChanged(bool isForceOffline) async {
    if (!isForceOffline) {
      widget.salesModeController.setMode(OfflineSalesMode.automatic);
      return;
    }
    if (_isShowingForceOfflineWarning) return;

    _isShowingForceOfflineWarning = true;
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const ForceOfflineWarningDialog(),
      );
      if (!mounted || confirmed != true) return;
      widget.salesModeController.setMode(OfflineSalesMode.forceOffline);
    } finally {
      if (mounted) {
        setState(() => _isShowingForceOfflineWarning = false);
      }
    }
  }

  Widget _buildSalesModeControl() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mode Penjualan',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                Text(
                  widget.isForceOffline ? 'Offline' : 'Otomatis',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          Switch(
            key: const ValueKey('sales-mode-switch'),
            value: widget.isForceOffline,
            onChanged: _isShowingForceOfflineWarning ? null : _onModeChanged,
          ),
        ],
      ),
      Text(widget.description, style: Theme.of(context).textTheme.bodySmall),
    ],
  );

  @override
  Widget build(BuildContext context) => _buildSalesModeControl();
}

class OfflineSalesStatusPanel extends StatelessWidget {
  const OfflineSalesStatusPanel({
    super.key,
    required this.networkStatusController,
    required this.salesModeController,
    this.queueCount,
    this.onOpenQueue,
  });

  final OfflineNetworkStatusController? networkStatusController;
  final OfflineSalesModeController salesModeController;
  final Future<int>? queueCount;
  final VoidCallback? onOpenQueue;

  @override
  Widget build(BuildContext context) {
    final controller = networkStatusController;
    final showQueueInfo = queueCount != null && onOpenQueue != null;
    if (controller == null) {
      return CatalogOfflineStatusBanner(
        status: OfflineNetworkStatus.checking,
        salesModeController: salesModeController,
        queueCount: queueCount ?? Future<int>.value(0),
        autoCloseSettingsError: null,
        onOpenQueue: onOpenQueue ?? _ignoreQueueAction,
        buildAutoCloseWarning: (_, _) => null,
        showQueueInfo: showQueueInfo,
      );
    }

    return StreamBuilder<OfflineNetworkStatus>(
      stream: controller.statusChanges,
      initialData: controller.status,
      builder: (context, snapshot) => CatalogOfflineStatusBanner(
        status: snapshot.data ?? controller.status,
        salesModeController: salesModeController,
        queueCount: queueCount ?? Future<int>.value(0),
        autoCloseSettingsError: null,
        onOpenQueue: onOpenQueue ?? _ignoreQueueAction,
        buildAutoCloseWarning: (_, _) => null,
        showQueueInfo: showQueueInfo,
      ),
    );
  }

  static void _ignoreQueueAction() {}
}
