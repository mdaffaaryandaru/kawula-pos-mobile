import 'package:kawula_pos/features/auth/domain/entities/auth_user.dart';
import 'package:kawula_pos/features/offline/application/offline_sales_repository_factory.dart';
import 'package:kawula_pos/features/offline/data/cache/offline_master_data_cache.dart';
import 'package:kawula_pos/features/offline/data/database/daos/offline_transactions_dao.dart';
import 'package:kawula_pos/features/offline/data/repositories/offline_checkout_repository.dart';
import 'package:kawula_pos/features/offline/domain/policies/offline_sales_policy.dart';
import 'package:kawula_pos/features/offline/domain/services/offline_sales_mode_controller.dart';
import 'package:kawula_pos/features/outlets/data/repositories/offline_cached_outlets_repository.dart';
import 'package:kawula_pos/features/outlets/domain/repositories/outlets_repository.dart';
import 'package:kawula_pos/features/products/data/repositories/offline_cached_catalog_repository.dart';
import 'package:kawula_pos/features/products/domain/repositories/catalog_repository.dart';
import 'package:kawula_pos/features/shifts/data/repositories/offline_cached_shifts_repository.dart';
import 'package:kawula_pos/features/shifts/domain/entities/active_shift.dart';
import 'package:kawula_pos/features/shifts/domain/repositories/shifts_repository.dart';
import 'package:kawula_pos/features/transactions/data/repositories/offline_cached_checkout_repository.dart';
import 'package:kawula_pos/features/transactions/domain/repositories/checkout_repository.dart';

class OfflineSalesRepositoryFactoryImpl
    implements OfflineSalesRepositoryFactory {
  const OfflineSalesRepositoryFactoryImpl({
    required CatalogRepository catalogRepository,
    required CheckoutRepository checkoutRepository,
    required ShiftsRepository shiftsRepository,
    required OfflineMasterDataCache? masterDataCache,
    required OfflineTransactionsDao? offlineTransactionsDao,
    required OfflineSalesModeController salesModeController,
  }) : this._(
         catalogRepository: catalogRepository,
         checkoutRepository: checkoutRepository,
         shiftsRepository: shiftsRepository,
         masterDataCache: masterDataCache,
         offlineTransactionsDao: offlineTransactionsDao,
         salesModeController: salesModeController,
       );

  const OfflineSalesRepositoryFactoryImpl._({
    required this._catalogRepository,
    required this._checkoutRepository,
    required this._shiftsRepository,
    required this._masterDataCache,
    required this._offlineTransactionsDao,
    required this._salesModeController,
  });

  final CatalogRepository _catalogRepository;
  final CheckoutRepository _checkoutRepository;
  final ShiftsRepository _shiftsRepository;
  final OfflineMasterDataCache? _masterDataCache;
  final OfflineTransactionsDao? _offlineTransactionsDao;
  final OfflineSalesModeController _salesModeController;

  @override
  ShiftsRepository shiftsRepositoryFor(AuthUser user) {
    final cache = _masterDataCache;
    if (cache == null || !canUseOfflineSales(user.userRole)) {
      return _shiftsRepository;
    }
    return OfflineCachedShiftsRepository(
      _shiftsRepository,
      cache,
      ownerUserId: user.id,
      role: user.role,
    );
  }

  @override
  OfflineSalesRepositoryScope createScope({
    required AuthUser user,
    required ActiveShift shift,
    OutletsRepository? outletsRepository,
  }) {
    final scopedCache = _masterDataCache?.forRole(
      role: user.role,
      userId: user.id,
      outletId: shift.outletId,
    );
    if (scopedCache == null) {
      final unavailableCache = const OfflineMasterDataCache.disabled();
      return OfflineSalesRepositoryScope(
        catalogRepository: OfflineCachedCatalogRepository(
          _catalogRepository,
          unavailableCache,
          salesModeController: _salesModeController,
        ),
        checkoutRepository: OfflineCachedCheckoutRepository(
          _checkoutRepository,
          unavailableCache,
          salesModeController: _salesModeController,
        ),
        outletsRepository: outletsRepository == null
            ? null
            : OfflineCachedOutletsRepository(
                outletsRepository,
                unavailableCache,
                salesModeController: _salesModeController,
              ),
        networkStatus: null,
        salesModeController: _salesModeController,
      );
    }

    final catalogRepository = OfflineCachedCatalogRepository(
      _catalogRepository,
      scopedCache,
      offlineTransactionsDao: _offlineTransactionsDao,
      salesModeController: _salesModeController,
    );
    final cachedCheckoutRepository = OfflineCachedCheckoutRepository(
      _checkoutRepository,
      scopedCache,
      salesModeController: _salesModeController,
    );
    final cachedOutletsRepository = outletsRepository == null
        ? null
        : OfflineCachedOutletsRepository(
            outletsRepository,
            scopedCache,
            salesModeController: _salesModeController,
          );
    final transactionsDao = _offlineTransactionsDao;
    final checkoutCatalogRepository = OfflineCachedCatalogRepository(
      _catalogRepository,
      scopedCache,
      salesModeController: _salesModeController,
    );
    final CheckoutRepository checkoutRepository = transactionsDao == null
        ? cachedCheckoutRepository
        : OfflineCheckoutRepository(
            cachedCheckoutRepository,
            scopedCache,
            transactionsDao,
            user: user,
            shift: shift,
            catalogRepository: checkoutCatalogRepository,
            salesModeController: _salesModeController,
          );
    return OfflineSalesRepositoryScope(
      catalogRepository: catalogRepository,
      checkoutRepository: checkoutRepository,
      outletsRepository: cachedOutletsRepository,
      networkStatus: scopedCache,
      salesModeController: _salesModeController,
    );
  }
}
