import 'dart:async';

// Flutter imports:
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
// Package imports:
import 'package:flutter_bloc/flutter_bloc.dart';
// Project imports:
import 'package:kawula_pos/features/auth/domain/entities/auth_user.dart';
import 'package:kawula_pos/features/auth/domain/entities/user_role.dart';
import 'package:kawula_pos/features/offline/domain/policies/offline_sales_policy.dart';
import 'package:kawula_pos/features/offline/domain/repositories/offline_transaction_queue_repository.dart';
import 'package:kawula_pos/features/offline/domain/services/offline_network_status_controller.dart';
import 'package:kawula_pos/features/offline/domain/services/offline_sales_cache_status.dart';
import 'package:kawula_pos/features/offline/domain/services/offline_sales_mode_controller.dart';
import 'package:kawula_pos/features/offline/domain/services/offline_transaction_sync.dart';
import 'package:kawula_pos/features/offline/presentation/pages/offline_transaction_queue_page.dart';
import 'package:kawula_pos/features/outlets/domain/repositories/outlets_repository.dart';
import 'package:kawula_pos/features/outlets/presentation/bloc/outlets_cubit.dart';
import 'package:kawula_pos/features/outlets/presentation/bloc/outlets_state.dart';
import 'package:kawula_pos/features/products/domain/entities/cart_item.dart';
import 'package:kawula_pos/features/products/domain/entities/catalog_product.dart';
import 'package:kawula_pos/features/products/presentation/bloc/cart_cubit.dart';
import 'package:kawula_pos/features/products/presentation/bloc/cart_state.dart';
import 'package:kawula_pos/features/products/presentation/bloc/catalog_cubit.dart';
import 'package:kawula_pos/features/products/presentation/bloc/catalog_state.dart';
import 'package:kawula_pos/features/products/presentation/pages/product_cart_sheet.dart';
import 'package:kawula_pos/features/products/presentation/pages/product_variant_dialog.dart';
import 'package:kawula_pos/features/products/presentation/widgets/catalog_cart_summary.dart';
import 'package:kawula_pos/features/products/presentation/widgets/catalog_offline_status_widgets.dart';
import 'package:kawula_pos/features/products/presentation/widgets/catalog_open_bills_panel.dart';
import 'package:kawula_pos/features/products/presentation/widgets/catalog_product_browser.dart';
import 'package:kawula_pos/features/products/presentation/widgets/catalog_shift_widgets.dart';
import 'package:kawula_pos/features/shifts/domain/entities/active_shift.dart';
import 'package:kawula_pos/features/shifts/presentation/widgets/auto_close_shift_schedule.dart';
import 'package:kawula_pos/features/store_settings/domain/entities/store_settings.dart';
import 'package:kawula_pos/features/store_settings/domain/repositories/auto_close_settings_provider.dart';
import 'package:kawula_pos/features/transactions/domain/entities/checkout.dart';
import 'package:kawula_pos/features/transactions/domain/repositories/checkout_repository.dart';
import 'package:kawula_pos/framework/core/network/network_error_handler.dart';
import 'package:kawula_pos/theme/app_colors.dart';

class CatalogPage extends StatefulWidget {
  const CatalogPage({
    super.key,
    required this.user,
    required this.checkoutRepository,
    required this.offlineTransactionQueueRepository,
    required this.outletId,
    required this.activeShift,
    required this.onManageShift,
    this.onOpenOfflineReconciliation,
    this.offlineTransactionSyncService,
    required this.autoCloseSettingsProvider,
    this.offlineNetworkStatusController,
    required this.salesModeController,
    this.outletsRepository,
  });

  final AuthUser user;
  final CheckoutRepository checkoutRepository;
  final OfflineTransactionQueueRepository offlineTransactionQueueRepository;
  final String? outletId;
  final ActiveShift activeShift;
  final VoidCallback onManageShift;
  final VoidCallback? onOpenOfflineReconciliation;
  final OfflineTransactionSync? offlineTransactionSyncService;
  final AutoCloseSettingsProvider autoCloseSettingsProvider;
  final OfflineNetworkStatusController? offlineNetworkStatusController;
  final OfflineSalesModeController salesModeController;
  final OutletsRepository? outletsRepository;

  @override
  State<CatalogPage> createState() => CatalogPageState();
}

class CatalogPageState extends State<CatalogPage> {
  final _searchController = TextEditingController();
  final _openBillsKey = GlobalKey<CatalogOpenBillsSectionState>();
  late Future<int> _queueCountFuture;
  Timer? _offlineStatusTimer;
  StoreSettings? _autoCloseSettings;
  bool _autoCloseSettingsAreEstimated = false;
  String? _autoCloseSettingsError;
  int _catalogRefreshVersion = 0;
  OutletsCubit? _outletsCubit;
  Future<void>? _outletsLoadFuture;
  OfflineSalesCacheStatus? _offlineSalesCacheStatus;
  String? _offlineSalesCacheError;

  @override
  void dispose() {
    _offlineStatusTimer?.cancel();
    _outletsCubit?.close();
    _searchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    final outletsRepository = widget.outletsRepository;
    if (outletsRepository != null) {
      _outletsCubit = OutletsCubit(outletsRepository);
      _outletsLoadFuture = _outletsCubit!.load();
    }
    unawaited(_prepareOfflineSalesCache());
    _queueCountFuture = _countQueueItems();
    if (widget.user.userRole == UserRole.cashier) {
      _loadAutoCloseSettings();
    }
    if (canUseOfflineSales(widget.user.userRole)) {
      _offlineStatusTimer = Timer.periodic(
        const Duration(minutes: 1),
        (_) => _refreshOfflineStatus(),
      );
    }
  }

  Future<void> _prepareOfflineSalesCache() async {
    final catalogCubit = context.read<CatalogCubit>();
    final work = <Future<void>>[
      catalogCubit.load(),
      _outletsLoadFuture ?? Future<void>.value(),
    ];
    final checkoutRepository = widget.checkoutRepository;
    final OfflineSalesCacheStatusProvider? checkoutCacheProvider =
        checkoutRepository is OfflineSalesCacheStatusProvider
        ? checkoutRepository as OfflineSalesCacheStatusProvider
        : null;
    if (checkoutCacheProvider != null) {
      work
        ..add(checkoutRepository.getSettings().then((_) {}))
        ..add(checkoutRepository.getPaymentMethods().then((_) {}));
    }
    Object? preparationError;
    try {
      await Future.wait(work);
    } on Exception catch (error) {
      preparationError = error;
    }

    OfflineSalesCacheStatus status;
    try {
      status = checkoutCacheProvider != null
          ? await checkoutCacheProvider.getOfflineSalesCacheStatus()
          : const OfflineSalesCacheStatus(isReady: false);
    } on Exception catch (error) {
      preparationError ??= error;
      status = const OfflineSalesCacheStatus(isReady: false);
    }
    final catalogIsLoaded = catalogCubit.state is CatalogLoaded;
    final outletsAreLoaded = _outletsCubit?.state is OutletsLoaded;
    if (!mounted) return;
    setState(() {
      _offlineSalesCacheStatus = OfflineSalesCacheStatus(
        isReady: status.isReady && catalogIsLoaded && outletsAreLoaded,
        lastUpdatedAt: status.lastUpdatedAt,
      );
      _offlineSalesCacheError = preparationError == null
          ? null
          : userFacingErrorMessage(preparationError);
    });
  }

  Future<void> refreshCatalog() async {
    final catalogCubit = context.read<CatalogCubit>();
    await catalogCubit.refresh();
    if (!mounted) return;
    final catalogState = catalogCubit.state;
    if (catalogState is CatalogLoaded) {
      context.read<CartCubit>().updateStockFromProducts(catalogState.products);
    }

    setState(() {
      _catalogRefreshVersion++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.dashboardBackground,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.asset(
                'assets/images/logo.jpg',
                width: 36,
                height: 36,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 10),
            const Text('Pilih produk'),
          ],
        ),
        actions: [
          if (widget.user.userRole == UserRole.admin &&
              widget.onOpenOfflineReconciliation != null)
            IconButton(
              tooltip: 'Pencocokan transaksi offline',
              onPressed: widget.onOpenOfflineReconciliation,
              icon: const Icon(Icons.fact_check_outlined),
            ),
          if (canUseOfflineSales(widget.user.userRole) &&
              widget.offlineTransactionSyncService != null)
            CatalogOfflineQueueButton(
              queueCount: _queueCountFuture,
              onOpenQueue: () => _openQueuePage(context),
            ),
          BlocBuilder<CartCubit, CartState>(
            builder: (context, cart) => Padding(
              padding: const EdgeInsets.only(right: 8),
              child: IconButton.filledTonal(
                tooltip: 'Buka keranjang',
                onPressed: () => _showCart(context),
                icon: Badge(
                  isLabelVisible: cart.totalQuantity > 0,
                  label: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    transitionBuilder: (child, animation) =>
                        ScaleTransition(scale: animation, child: child),
                    child: Text(
                      '${cart.totalQuantity}',
                      key: ValueKey(cart.totalQuantity),
                    ),
                  ),
                  child: const Icon(Icons.shopping_bag_outlined),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          _offlineQueueAndWarnings(context),
          CatalogActiveShiftBanner(
            shift: widget.activeShift,
            onManageShift: widget.onManageShift,
          ),
          CatalogOpenBillsSection(
            key: _openBillsKey,
            checkoutRepository: widget.checkoutRepository,
            onEditOpenBill: _editOpenBill,
            canUseServerActions: _canUseServerOpenBillActions,
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: refreshCatalog,
              child: BlocBuilder<CatalogCubit, CatalogState>(
                builder: (context, state) {
                  return switch (state) {
                    CatalogLoading() => const Center(
                      child: CircularProgressIndicator(),
                    ),
                    CatalogFailure() => _CatalogFailure(message: state.message),
                    CatalogLoaded() => BlocBuilder<CartCubit, CartState>(
                      builder: (context, cart) => CatalogProductBrowser(
                        state: state,
                        searchController: _searchController,
                        onProductTap: (product) => _addToCart(context, product),
                        refreshVersion: _catalogRefreshVersion,
                        canAddProduct: (product) {
                          if (cart.editingOpenBillId == null) {
                            return product.stockStatus ==
                                ProductStockStatus.available;
                          }
                          return cart.validateProductQuantity(
                                product,
                                quantity: 1,
                              ) ==
                              null;
                        },
                      ),
                    ),
                  };
                },
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: BlocBuilder<CartCubit, CartState>(
        builder: (context, cart) => CatalogCartSummary(
          cart: cart,
          onOpenCart: () => _showCart(context),
        ),
      ),
    );
  }

  void _refreshCatalogProducts() {
    if (!mounted) return;
    context.read<CatalogCubit>().refreshProducts();
    _refreshOfflineStatus();
  }

  Future<int> _countQueueItems() async {
    if (!canUseOfflineSales(widget.user.userRole)) {
      return 0;
    }
    return widget.offlineTransactionQueueRepository
        .getUnresolvedTransactionCount(
          ownerUserId: widget.user.id,
          outletId: widget.outletId ?? widget.activeShift.outletId ?? '',
          shiftId: widget.activeShift.id,
        );
  }

  void _refreshOfflineStatus() {
    if (!mounted || !canUseOfflineSales(widget.user.userRole)) return;
    setState(() {
      _queueCountFuture = _countQueueItems();
    });
  }

  Future<void> _loadAutoCloseSettings() async {
    if (widget.user.userRole != UserRole.cashier) return;

    final result = await widget.autoCloseSettingsProvider.getAutoCloseSettings(
      role: widget.user.role,
      userId: widget.user.id,
      outletId: widget.outletId ?? widget.activeShift.outletId,
    );
    if (!mounted) return;
    final settings = result.settings;
    setState(() {
      _autoCloseSettings = settings;
      _autoCloseSettingsAreEstimated = result.isEstimated;
      _autoCloseSettingsError =
          settings != null &&
              AutoCloseShiftSchedule.nextClosingAt(
                    settings.autoCloseShiftTime,
                    DateTime.now(),
                  ) ==
                  null
          ? 'Format waktu auto-close tidak valid.'
          : result.errorMessage;
    });
  }

  Future<void> _openQueuePage(BuildContext context) async {
    final syncService = widget.offlineTransactionSyncService;
    if (!canUseOfflineSales(widget.user.userRole) || syncService == null) {
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OfflineTransactionQueuePage(
          user: widget.user,
          outletId: widget.outletId ?? widget.activeShift.outletId ?? '',
          shiftId: widget.activeShift.id,
          queueRepository: widget.offlineTransactionQueueRepository,
          syncService: syncService,
          offlineNetworkStatusController: widget.offlineNetworkStatusController,
        ),
      ),
    );
    _refreshOfflineStatus();
  }

  Widget _offlineQueueAndWarnings(BuildContext context) {
    if (!canUseOfflineSales(widget.user.userRole) ||
        widget.offlineTransactionSyncService == null) {
      return const SizedBox.shrink();
    }

    final networkStatus = widget.offlineNetworkStatusController;
    if (networkStatus == null) {
      return CatalogOfflineStatusBanner(
        status: OfflineNetworkStatus.checking,
        salesModeController: widget.salesModeController,
        queueCount: _queueCountFuture,
        autoCloseSettingsError: _autoCloseSettingsError,
        onOpenQueue: () => _openQueuePage(context),
        buildAutoCloseWarning: (context, count) => CatalogAutoCloseWarning(
          settings: _autoCloseSettings,
          isEstimated: _autoCloseSettingsAreEstimated,
          queueCount: count,
          onOpenQueue: () => _openQueuePage(context),
        ),
        showStatusAndMode: false,
        showQueueInfo: false,
      );
    }

    return StreamBuilder<OfflineNetworkStatus>(
      stream: networkStatus.statusChanges,
      initialData: networkStatus.status,
      builder: (context, snapshot) => CatalogOfflineStatusBanner(
        status: snapshot.data ?? networkStatus.status,
        salesModeController: widget.salesModeController,
        queueCount: _queueCountFuture,
        autoCloseSettingsError: _autoCloseSettingsError,
        onOpenQueue: () => _openQueuePage(context),
        buildAutoCloseWarning: (context, count) => CatalogAutoCloseWarning(
          settings: _autoCloseSettings,
          isEstimated: _autoCloseSettingsAreEstimated,
          queueCount: count,
          onOpenQueue: () => _openQueuePage(context),
        ),
        showStatusAndMode: false,
        showQueueInfo: false,
      ),
    );
  }

  Future<void> _addToCart(BuildContext context, CatalogProduct product) async {
    final cartCubit = context.read<CartCubit>();
    final issue = cartCubit.state.validateProductQuantity(product, quantity: 1);
    if (issue != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(issue.message)));
      return;
    }

    final selected = product.variantGroups.isEmpty
        ? const <SelectedProductVariant>[]
        : await showProductVariantDialog(context, product);
    if (selected == null || !context.mounted) return;
    final message = cartCubit.addProduct(product, selectedVariants: selected);
    if (message != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
      return;
    }
    HapticFeedback.selectionClick();
  }

  void _showCart(BuildContext context) {
    _showCartSheet(context);
  }

  Future<void> _showCartSheet(BuildContext context) async {
    final cartCubit = context.read<CartCubit>();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => BlocProvider.value(
        value: cartCubit,
        child: ProductCartSheet(
          checkoutRepository: widget.checkoutRepository,
          activeShift: widget.activeShift,
          offlineSalesCacheStatus: _offlineSalesCacheStatus,
          offlineSalesCacheError: _offlineSalesCacheError,
          salesModeController: widget.salesModeController,
          networkStatusController: widget.offlineNetworkStatusController,
          outletsCubit: _outletsCubit,
          orderNumberForTable: (tableNumber, {replacingTransactionId}) =>
              _openBillsKey.currentState?.orderNumberForTable(
                tableNumber,
                replacingTransactionId: replacingTransactionId,
              ),
          onCheckoutReturn: () async {
            await _openBillsKey.currentState?.reload();
            _refreshOfflineStatus();
          },
          onTransactionSuccess: _refreshCatalogProducts,
          onOpenBillChanged: () async {
            await _openBillsKey.currentState?.reload();
          },
        ),
      ),
    );
  }

  Future<void> _editOpenBill(TransactionRecord listedTransaction) async {
    if (!_canUseServerOpenBillActions()) {
      throw const _OpenBillEditException(
        'Edit Open Bill hanya tersedia saat jaringan online dan Mode Penjualan bukan offline.',
      );
    }
    if (listedTransaction.id.startsWith('OFF-')) {
      throw const _OpenBillEditException(
        'Open Bill offline tidak dapat dimuat ke keranjang server.',
      );
    }

    final cartCubit = context.read<CartCubit>();
    if (!cartCubit.state.isEmpty) {
      final replaceCart = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Ganti isi keranjang?'),
          content: const Text(
            'Produk yang sedang ada di keranjang akan diganti dengan isi Open Bill ini.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Kembali'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Lanjutkan'),
            ),
          ],
        ),
      );
      if (replaceCart != true || !mounted) return;
    }

    final transaction = (await widget.checkoutRepository.getTransaction(
      listedTransaction.id,
    )).withFallbackDetails(listedTransaction);
    if (!mounted) return;
    if (!transaction.isPending) {
      throw const _OpenBillEditException(
        'Open Bill sudah tidak berstatus pending. Muat ulang daftar.',
      );
    }
    if (transaction.outletId.isEmpty) {
      throw const _OpenBillEditException(
        'ID outlet pada Open Bill tidak tersedia. Open Bill lama tidak diubah.',
      );
    }

    final catalogCubit = context.read<CatalogCubit>();
    await catalogCubit.refresh();
    if (!mounted) return;
    final catalogState = catalogCubit.state;
    if (catalogState is! CatalogLoaded) {
      throw _OpenBillEditException(
        catalogState is CatalogFailure
            ? catalogState.message
            : 'Katalog belum siap. Open Bill lama tidak diubah.',
      );
    }
    final productsById = {
      for (final product in catalogState.products) product.id: product,
    };
    final cartItems = <CartItem>[];
    for (final item in transaction.items) {
      final product = productsById[item.productId];
      if (item.productId.isEmpty || product == null || !product.isActive) {
        throw _OpenBillEditException(
          'Produk "${item.productName}" tidak tersedia di katalog. '
          'Open Bill lama tidak diubah.',
        );
      }

      final selectedVariants = <SelectedProductVariant>[];
      for (final selected in item.selectedVariants) {
        ProductVariantGroup? group;
        for (final candidate in product.variantGroups) {
          if (candidate.name == selected.groupName) {
            group = candidate;
            break;
          }
        }
        if (group == null) {
          throw _OpenBillEditException(
            'Grup varian "${selected.groupName}" pada ${item.productName} '
            'tidak dapat dipulihkan. Open Bill lama tidak diubah.',
          );
        }
        ProductVariantOption? option;
        for (final candidate in group.options) {
          final matches = selected.optionId != null
              ? candidate.id == selected.optionId
              : candidate.name == selected.optionName;
          if (matches) {
            option = candidate;
            break;
          }
        }
        if (option == null ||
            option.name != selected.optionName ||
            option.priceAdjustment != selected.priceAdjustment) {
          throw _OpenBillEditException(
            'Varian "${selected.optionName}" pada ${item.productName} '
            'sudah berubah atau tidak tersedia. Open Bill lama tidak diubah.',
          );
        }
        selectedVariants.add(
          SelectedProductVariant(
            groupName: group.name,
            optionName: option.name,
            optionId: option.id,
            priceAdjustment: option.priceAdjustment,
          ),
        );
      }

      for (final group in product.variantGroups) {
        final count = selectedVariants
            .where((variant) => variant.groupName == group.name)
            .length;
        if (count < group.minSelection || count > group.maxSelection) {
          throw _OpenBillEditException(
            'Pilihan varian ${item.productName} tidak lagi valid. '
            'Open Bill lama tidak diubah.',
          );
        }
      }
      cartItems.add(
        CartItem(
          product: product,
          quantity: item.quantity,
          selectedVariants: List.unmodifiable(selectedVariants),
          notes: item.notes,
        ),
      );
    }
    if (cartItems.isEmpty) {
      throw const _OpenBillEditException(
        'Open Bill tidak memiliki produk yang dapat dipulihkan.',
      );
    }

    cartCubit.loadOpenBill(
      transactionId: transaction.id,
      items: cartItems,
      outletId: transaction.outletId,
      outletName: transaction.outletName,
      tableNumber: transaction.tableNumber,
      receiptNotes: transaction.notes,
      memberId: transaction.memberId.isEmpty ? null : transaction.memberId,
      memberName: transaction.memberName,
      memberPhoneNumber: transaction.memberPhoneNumber,
      useServiceCharge: transaction.serviceCharge > 0,
    );
    await _showCartSheet(context);
  }

  bool _canUseServerOpenBillActions() {
    if (widget.salesModeController.mode == OfflineSalesMode.forceOffline) {
      return false;
    }
    final network = widget.offlineNetworkStatusController;
    return network == null || network.status == OfflineNetworkStatus.online;
  }
}

class _OpenBillEditException implements Exception {
  const _OpenBillEditException(this.message);

  final String message;

  @override
  String toString() => message;
}

class _CatalogFailure extends StatelessWidget {
  const _CatalogFailure({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, size: 48),
            const SizedBox(height: 12),
            const Text(
              'Katalog belum dapat dimuat',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: context.read<CatalogCubit>().load,
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
