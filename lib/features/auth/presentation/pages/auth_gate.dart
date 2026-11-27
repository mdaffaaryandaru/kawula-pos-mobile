// Flutter imports:
import 'package:flutter/material.dart';
// Package imports:
import 'package:flutter_bloc/flutter_bloc.dart';
// Project imports:
import 'package:kawula_pos/features/auth/domain/entities/user_role.dart';
import 'package:kawula_pos/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:kawula_pos/features/auth/presentation/bloc/auth_state.dart';
import 'package:kawula_pos/features/auth/presentation/pages/login_page.dart';
import 'package:kawula_pos/features/auth/presentation/widgets/auth_loading_view.dart';
import 'package:kawula_pos/features/auth/presentation/widgets/auth_session_failure_view.dart';
import 'package:kawula_pos/features/balances/domain/repositories/balances_repository.dart';
import 'package:kawula_pos/features/dashboard/application/admin_dependencies.dart';
import 'package:kawula_pos/features/dashboard/presentation/pages/admin_navigation_page.dart';
import 'package:kawula_pos/features/dashboard/presentation/pages/cashier_navigation_page.dart';
import 'package:kawula_pos/features/offline/application/offline_sales_repository_factory.dart';
import 'package:kawula_pos/features/offline/domain/repositories/offline_transaction_queue_repository.dart';
import 'package:kawula_pos/features/offline/domain/services/offline_network_status_controller.dart';
import 'package:kawula_pos/features/offline/domain/services/offline_sales_mode_controller.dart';
import 'package:kawula_pos/features/offline/domain/services/offline_transaction_sync.dart';
import 'package:kawula_pos/features/store_settings/domain/repositories/auto_close_settings_provider.dart';
import 'package:kawula_pos/features/transactions/domain/repositories/checkout_repository.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({
    super.key,
    required this.adminDependencies,
    required this.checkoutRepository,
    required this.offlineTransactionQueueRepository,
    required this.offlineSalesRepositoryFactory,
    required this.balancesRepository,
    required this.autoCloseSettingsProvider,
    this.offlineNetworkStatusController,
    this.offlineSalesModeController,
    this.offlineTransactionSyncService,
  });

  final AdminDependencies adminDependencies;
  final CheckoutRepository checkoutRepository;
  final OfflineTransactionQueueRepository offlineTransactionQueueRepository;
  final OfflineSalesRepositoryFactory offlineSalesRepositoryFactory;
  final BalancesRepository balancesRepository;
  final AutoCloseSettingsProvider autoCloseSettingsProvider;
  final OfflineNetworkStatusController? offlineNetworkStatusController;
  final OfflineSalesModeController? offlineSalesModeController;
  final OfflineTransactionSync? offlineTransactionSyncService;

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthCubit, AuthState>(
      listenWhen: (previous, current) {
        if (previous is! AuthAuthenticated) return false;
        if (current is! AuthAuthenticated) return true;
        return previous.user.id != current.user.id ||
            previous.user.role != current.user.role;
      },
      listener: (_, _) => offlineSalesModeController?.resetToAutomatic(),
      child: BlocBuilder<AuthCubit, AuthState>(
        builder: (context, state) {
          return switch (state) {
            AuthChecking() => const AuthLoadingView(),
            AuthSubmitting() => const LoginPage(),
            AuthUnauthenticated() => LoginPage(
              errorMessage: state.errorMessage,
            ),
            AuthAuthenticated() when state.user.userRole == UserRole.admin =>
              AdminNavigationPage(
                key: ValueKey<(String, String)>((
                  state.user.id,
                  state.user.role,
                )),
                admin: state.user,
                adminDependencies: adminDependencies,
                shiftsRepository: offlineSalesRepositoryFactory
                    .shiftsRepositoryFor(state.user),
                offlineNetworkStatusController: offlineNetworkStatusController,
                offlineSalesModeController: offlineSalesModeController,
                offlineTransactionSyncService: offlineTransactionSyncService,
                checkoutRepository: checkoutRepository,
                offlineTransactionQueueRepository:
                    offlineTransactionQueueRepository,
                offlineSalesRepositoryFactory: offlineSalesRepositoryFactory,
                balancesRepository: balancesRepository,
                autoCloseSettingsProvider: autoCloseSettingsProvider,
              ),
            AuthAuthenticated()
                when state.user.userRole == UserRole.cashier &&
                    offlineNetworkStatusController != null =>
              CashierNavigationPage(
                key: ValueKey<(String, String)>((
                  state.user.id,
                  state.user.role,
                )),
                user: state.user,
                offlineNetworkStatusController: offlineNetworkStatusController,
                offlineSalesModeController: offlineSalesModeController,
                shiftsRepository: offlineSalesRepositoryFactory
                    .shiftsRepositoryFor(state.user),
                checkoutRepository: checkoutRepository,
                offlineTransactionQueueRepository:
                    offlineTransactionQueueRepository,
                offlineSalesRepositoryFactory: offlineSalesRepositoryFactory,
                balancesRepository: balancesRepository,
                offlineTransactionSyncService: offlineTransactionSyncService,
                autoCloseSettingsProvider: autoCloseSettingsProvider,
                outletsRepository: adminDependencies.outletsRepository,
              ),
            AuthAuthenticated() => CashierNavigationPage(
              key: ValueKey<(String, String)>((state.user.id, state.user.role)),
              user: state.user,
              offlineSalesModeController: offlineSalesModeController,
              shiftsRepository: offlineSalesRepositoryFactory
                  .shiftsRepositoryFor(state.user),
              checkoutRepository: checkoutRepository,
              offlineTransactionQueueRepository:
                  offlineTransactionQueueRepository,
              offlineSalesRepositoryFactory: offlineSalesRepositoryFactory,
              balancesRepository: balancesRepository,
              offlineTransactionSyncService: offlineTransactionSyncService,
              autoCloseSettingsProvider: autoCloseSettingsProvider,
              outletsRepository: adminDependencies.outletsRepository,
            ),
            AuthSessionFailure() => AuthSessionFailureView(
              message: state.message,
            ),
          };
        },
      ),
    );
  }
}
