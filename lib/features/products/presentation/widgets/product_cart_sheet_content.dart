import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kawula_pos/features/offline/domain/services/offline_network_status_controller.dart';
import 'package:kawula_pos/features/offline/domain/services/offline_sales_cache_status.dart';
import 'package:kawula_pos/features/offline/domain/services/offline_sales_mode_controller.dart';
import 'package:kawula_pos/features/outlets/domain/entities/outlet.dart';
import 'package:kawula_pos/features/outlets/presentation/bloc/outlets_cubit.dart';
import 'package:kawula_pos/features/outlets/presentation/bloc/outlets_state.dart';
import 'package:kawula_pos/features/products/domain/entities/cart_item.dart';
import 'package:kawula_pos/features/products/presentation/bloc/cart_cubit.dart';
import 'package:kawula_pos/features/products/presentation/bloc/cart_state.dart';
import 'package:kawula_pos/features/products/presentation/pages/product_formatters.dart';
import 'package:kawula_pos/features/products/presentation/widgets/cart_line_item_card.dart';
import 'package:kawula_pos/features/products/presentation/widgets/product_cart_sheet_fields.dart';
import 'package:kawula_pos/features/shifts/domain/entities/active_shift.dart';
import 'package:kawula_pos/features/transactions/domain/entities/checkout.dart';
import 'package:kawula_pos/features/transactions/domain/repositories/checkout_repository.dart';
import 'package:kawula_pos/features/transactions/presentation/widgets/checkout_member_widgets.dart';
import 'package:kawula_pos/theme/app_colors.dart';

class ProductCartSheetContent extends StatelessWidget {
  const ProductCartSheetContent({
    super.key,
    required this.checkoutRepository,
    required this.activeShift,
    required this.salesModeController,
    this.offlineSalesCacheStatus,
    this.offlineSalesCacheError,
    required this.networkStatusController,
    required this.outletsCubit,
    required this.settingsSnapshot,
    required this.scrollController,
    required this.onClearCart,
    required this.onEditNotes,
    required this.onEditVariants,
    required this.onCheckout,
    required this.onSaveOpenBill,
    required this.isSavingOpenBill,
  });

  final CheckoutRepository checkoutRepository;
  final ActiveShift activeShift;
  final OfflineSalesModeController salesModeController;
  final OfflineSalesCacheStatus? offlineSalesCacheStatus;
  final String? offlineSalesCacheError;
  final OfflineNetworkStatusController? networkStatusController;
  final OutletsCubit? outletsCubit;
  final AsyncSnapshot<CheckoutSettings> settingsSnapshot;
  final ScrollController scrollController;
  final VoidCallback onClearCart;
  final void Function(String selectionKey, String currentNotes) onEditNotes;
  final ValueChanged<CartItem> onEditVariants;
  final ValueChanged<CheckoutSettings?> onCheckout;
  final Future<void> Function(CartState cart, CheckoutAmountBreakdown amounts)?
  onSaveOpenBill;
  final bool isSavingOpenBill;

  @override
  Widget build(BuildContext context) => BlocBuilder<CartCubit, CartState>(
    builder: (context, cart) {
      final networkController = networkStatusController;
      final initialNetworkStatus =
          networkController?.status ?? OfflineNetworkStatus.checking;

      return StreamBuilder<OfflineSalesMode>(
        stream: salesModeController.modeChanges,
        initialData: salesModeController.mode,
        builder: (context, modeSnapshot) {
          final selectedMode = modeSnapshot.data ?? salesModeController.mode;
          if (networkController == null) {
            return _buildForOutletState(
              context,
              cart,
              selectedMode,
              initialNetworkStatus,
              outletsCubit?.state ??
                  const OutletsFailure('Daftar outlet belum tersedia.'),
            );
          }
          return StreamBuilder<OfflineNetworkStatus>(
            stream: networkController.statusChanges,
            initialData: initialNetworkStatus,
            builder: (context, networkSnapshot) => _buildForOutletState(
              context,
              cart,
              selectedMode,
              networkSnapshot.data ?? networkController.status,
              outletsCubit?.state ??
                  const OutletsFailure('Daftar outlet belum tersedia.'),
            ),
          );
        },
      );
    },
  );

  Widget _buildForOutletState(
    BuildContext context,
    CartState cart,
    OfflineSalesMode mode,
    OfflineNetworkStatus networkStatus,
    OutletsState outletState,
  ) {
    final outletController = outletsCubit;
    if (outletController == null) {
      return _buildContent(context, cart, mode, networkStatus, outletState);
    }
    return BlocBuilder<OutletsCubit, OutletsState>(
      bloc: outletController,
      builder: (context, state) =>
          _buildContent(context, cart, mode, networkStatus, state),
    );
  }

  Widget _buildContent(
    BuildContext context,
    CartState cart,
    OfflineSalesMode mode,
    OfflineNetworkStatus networkStatus,
    OutletsState outletState,
  ) {
    final isOfflineSales =
        mode == OfflineSalesMode.forceOffline ||
        networkStatus != OfflineNetworkStatus.online;
    final shiftOutletId = activeShift.outletId;
    final selectedOutletId = cart.selectedOutletId ?? shiftOutletId;
    final activeOutlets = outletState is OutletsLoaded
        ? outletState.outlets.where((outlet) => outlet.isActive).toList()
        : const <Outlet>[];
    final selectedOutlet = _findOutlet(activeOutlets, selectedOutletId);
    final offlineCacheReady =
        offlineSalesCacheStatus?.isReady == true &&
        outletState is OutletsLoaded;
    final isOutletValid =
        selectedOutlet != null && (!isOfflineSales || offlineCacheReady);
    final settings = settingsSnapshot.data;
    final amounts = settings == null
        ? null
        : CheckoutAmountBreakdown.calculate(
            taxableSubtotal: cart.estimatedSubtotal,
            discountAmount: cart.estimatedDiscount,
            settings: settings,
            useServiceCharge: cart.useServiceCharge,
          );

    return Column(
      children: [
        _CartSheetHeader(cart: cart, onClearCart: onClearCart),
        const Divider(height: 1),
        Expanded(
          child: cart.isEmpty
              ? const Center(child: Text('Keranjang masih kosong.'))
              : ListView.separated(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: cart.items.length + 5,
                  separatorBuilder: (_, index) => index < 5
                      ? const SizedBox(height: 12)
                      : const Divider(height: 20),
                  itemBuilder: (context, index) => _buildSection(
                    context,
                    cart,
                    index,
                    activeOutlets: activeOutlets,
                    selectedOutlet: selectedOutlet,
                    shiftOutletId: shiftOutletId,
                    selectedOutletId: selectedOutletId,
                    outletState: outletState,
                    isOfflineSales: isOfflineSales,
                    offlineCacheReady: offlineCacheReady,
                    isOutletValid: isOutletValid,
                    amounts: amounts,
                  ),
                ),
        ),
        if (!cart.isEmpty)
          _CartCheckoutFooter(
            cart: cart,
            amounts: amounts,
            isOutletValid: isOutletValid,
            onCheckout: () => onCheckout(settings),
            onSaveOpenBill: onSaveOpenBill == null || amounts == null
                ? null
                : () => onSaveOpenBill!(cart, amounts),
            isSavingOpenBill: isSavingOpenBill,
            isOfflineSales: isOfflineSales,
          ),
      ],
    );
  }

  Widget _buildSection(
    BuildContext context,
    CartState cart,
    int index, {
    required List<Outlet> activeOutlets,
    required Outlet? selectedOutlet,
    required String? shiftOutletId,
    required String? selectedOutletId,
    required OutletsState outletState,
    required bool isOfflineSales,
    required bool offlineCacheReady,
    required bool isOutletValid,
    required CheckoutAmountBreakdown? amounts,
  }) {
    if (index == 0) {
      final cartCubit = context.read<CartCubit>();
      return CartOutletAndTableFields(
        selectedOutletId: selectedOutletId,
        activeOutlets: activeOutlets,
        selectedOutlet: selectedOutlet,
        shiftOutletId: shiftOutletId,
        shiftOutletName: activeShift.outletName ?? '',
        outletState: outletState,
        isOfflineSales: isOfflineSales,
        offlineCacheReady: offlineCacheReady,
        isOutletValid: isOutletValid,
        onOutletChanged: (outletId) async {
          final outlet = _findOutlet(activeOutlets, outletId);
          if (outlet == null) return;
          if (!cart.isEmpty && outlet.id != selectedOutletId) {
            final confirmed = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Ganti outlet transaksi?'),
                content: Text(
                  'Katalog dan stok yang tersedia masih bersifat global. '
                  'Produk keranjang akan dipertahankan dan transaksi '
                  'dicatat pada ${outlet.name}.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Batal'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Ganti outlet'),
                  ),
                ],
              ),
            );
            if (!context.mounted || confirmed != true) return;
          }
          cartCubit.selectOutlet(outlet.id, outletName: outlet.name);
        },
        onRetryOutlets: outletsCubit?.load,
        offlineCacheStatus: offlineSalesCacheStatus,
        offlineCacheError: offlineSalesCacheError,
        tableNumber: cart.tableNumber,
        onTableNumberChanged: cartCubit.updateTableNumber,
      );
    }
    if (index == 1) {
      return CartReceiptNotesField(
        notes: cart.receiptNotes,
        onChanged: context.read<CartCubit>().updateReceiptNotes,
      );
    }
    if (index == 2) {
      return CartMemberSelector(
        repository: checkoutRepository,
        selectedMember: cart.selectedMember,
        preservedMemberId: cart.selectedMemberId,
        preservedMemberName: cart.selectedMemberName,
        preservedMemberPhoneNumber: cart.selectedMemberPhoneNumber,
        onChanged: context.read<CartCubit>().selectMember,
      );
    }
    if (index == 3) {
      return _buildServiceChargeOption(context, cart);
    }
    if (index == 4) {
      return _buildPaymentEstimate(amounts);
    }

    final item = cart.items[index - 5];
    final cartCubit = context.read<CartCubit>();
    return CartLineItemCard(
      item: item,
      onRemove: () => cartCubit.remove(item.selectionKey),
      onDecrement: () => cartCubit.decrement(item.selectionKey),
      onIncrement: () {
        final message = cartCubit.increment(item.selectionKey);
        if (message != null) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(message)));
        }
      },
      onEditNotes: () => onEditNotes(item.selectionKey, item.notes),
      onEditVariants: () => onEditVariants(item),
    );
  }

  Widget _buildServiceChargeOption(BuildContext context, CartState cart) {
    final settings = settingsSnapshot.data;
    return Card(
      child: CheckboxListTile(
        key: const ValueKey('cart-service-charge-checkbox'),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
        dense: true,
        visualDensity: VisualDensity.compact,
        controlAffinity: ListTileControlAffinity.leading,
        title: const Text('Gunakan Biaya Layanan'),
        subtitle: settings == null
            ? null
            : Text(formatRupiah(settings.serviceCharge)),
        value: cart.useServiceCharge,
        onChanged: (value) =>
            context.read<CartCubit>().setServiceChargeEnabled(value ?? false),
      ),
    );
  }

  Widget _buildPaymentEstimate(CheckoutAmountBreakdown? amounts) {
    if (settingsSnapshot.hasError) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Estimasi pembayaran tidak dapat dimuat: '
            '${settingsSnapshot.error}',
          ),
        ),
      );
    }
    if (amounts == null) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: LinearProgressIndicator(),
        ),
      );
    }
    return CartPaymentEstimate(amounts: amounts);
  }
}

class _CartSheetHeader extends StatelessWidget {
  const _CartSheetHeader({required this.cart, required this.onClearCart});

  final CartState cart;
  final VoidCallback onClearCart;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
    child: Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: const Color(0xFFEAF1FF),
            borderRadius: BorderRadius.circular(13),
          ),
          child: const Icon(
            Icons.shopping_bag_outlined,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            'Keranjang (${cart.totalQuantity})',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        if (!cart.isEmpty)
          TextButton(onPressed: onClearCart, child: const Text('Kosongkan')),
        IconButton(
          tooltip: 'Tutup keranjang',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.close),
        ),
      ],
    ),
  );
}

class _CartCheckoutFooter extends StatelessWidget {
  const _CartCheckoutFooter({
    required this.cart,
    required this.amounts,
    required this.isOutletValid,
    required this.onCheckout,
    required this.onSaveOpenBill,
    required this.isSavingOpenBill,
    required this.isOfflineSales,
  });

  final CartState cart;
  final CheckoutAmountBreakdown? amounts;
  final bool isOutletValid;
  final VoidCallback onCheckout;
  final VoidCallback? onSaveOpenBill;
  final bool isSavingOpenBill;
  final bool isOfflineSales;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    minimum: const EdgeInsets.fromLTRB(20, 12, 20, 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                amounts == null ? 'Estimasi subtotal' : 'Estimasi pembayaran',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, .15),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                child: Text(
                  formatRupiah(amounts?.totalAmount ?? cart.estimatedSubtotal),
                  key: ValueKey(amounts?.totalAmount ?? cart.estimatedSubtotal),
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Total final dihitung oleh sistem.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: cart.editingOpenBillId != null
              ? (isOutletValid && !isSavingOpenBill && !isOfflineSales
                    ? onSaveOpenBill
                    : null)
              : (isOutletValid ? onCheckout : null),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          child: Text(
            isSavingOpenBill
                ? 'Menyimpan Open Bill...'
                : cart.editingOpenBillId != null
                ? 'Simpan Perubahan Open Bill'
                : 'Lanjut ke pembayaran',
          ),
        ),
      ],
    ),
  );
}

Outlet? _findOutlet(List<Outlet> outlets, String? outletId) {
  if (outletId == null) return null;
  for (final outlet in outlets) {
    if (outlet.id == outletId) return outlet;
  }
  return null;
}
