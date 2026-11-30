import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:kawula_pos/features/auth/domain/entities/auth_user.dart';
import 'package:kawula_pos/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:kawula_pos/features/balances/domain/repositories/balances_repository.dart';
import 'package:kawula_pos/features/dashboard/presentation/widgets/internet_required_notice.dart';
import 'package:kawula_pos/features/offline/domain/services/offline_network_status_controller.dart';
import 'package:kawula_pos/features/outlets/domain/repositories/outlets_repository.dart';
import 'package:kawula_pos/features/printer/domain/services/printer_service.dart';
import 'package:kawula_pos/features/printer/presentation/pages/printer_settings_page.dart';
import 'package:kawula_pos/features/transactions/domain/repositories/checkout_repository.dart';
import 'package:kawula_pos/features/transactions/presentation/pages/admin_transaction_report_page.dart';

class CashierManagementPage extends StatelessWidget {
  const CashierManagementPage({
    super.key,
    required this.cashier,
    required this.checkoutRepository,
    required this.balancesRepository,
    this.outletsRepository,
    this.offlineStatusBanner,
    this.networkStatusController,
    required this.onRefresh,
  });

  final AuthUser cashier;
  final CheckoutRepository checkoutRepository;
  final BalancesRepository balancesRepository;
  final OutletsRepository? outletsRepository;
  final Widget? offlineStatusBanner;
  final OfflineNetworkStatusController? networkStatusController;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final controller = networkStatusController;
    if (controller == null) {
      return _buildManagementPage(context, OfflineNetworkStatus.online);
    }

    return StreamBuilder<OfflineNetworkStatus>(
      stream: controller.statusChanges,
      initialData: controller.status,
      builder: (context, snapshot) =>
          _buildManagementPage(context, snapshot.data ?? controller.status),
    );
  }

  Widget _buildManagementPage(
    BuildContext context,
    OfflineNetworkStatus networkStatus,
  ) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manajemen')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ?offlineStatusBanner,
            Text('LAPORAN', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (networkStatus == OfflineNetworkStatus.online)
              Card(
                child: ListTile(
                  leading: Icon(
                    Icons.analytics_outlined,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  title: const Text('Laporan'),
                  subtitle: const Text(
                    'Lihat laporan transaksi dan penjualan.',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => AdminTransactionReportPage(
                        checkoutRepository: checkoutRepository,
                        balancesRepository: balancesRepository,
                        outletsRepository: outletsRepository,
                        canRecordExpenses: false,
                      ),
                    ),
                  ),
                ),
              )
            else
              InternetRequiredNotice(
                status: networkStatus,
                onRefresh: onRefresh,
              ),
            const SizedBox(height: 20),
            Text('PRINTER', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Card(
              child: ListTile(
                leading: Icon(
                  Icons.print_outlined,
                  color: Theme.of(context).colorScheme.primary,
                ),
                title: const Text('Printer Bluetooth'),
                subtitle: const Text(
                  'Pilih dan hubungkan printer struk thermal.',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => PrinterSettingsPage(
                      printerService: context.read<PrinterService>(),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text('AKUN', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Card(
              child: ListTile(
                leading: const Icon(Icons.account_circle_outlined),
                title: Text(cashier.name),
                subtitle: Text('${cashier.email} · ${cashier.role}'),
              ),
            ),
            Card(
              child: ListTile(
                leading: Icon(
                  Icons.logout_outlined,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: Text(
                  'Logout',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                subtitle: const Text('Keluar dari akun Kawula ini.'),
                onTap: context.read<AuthCubit>().logout,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
