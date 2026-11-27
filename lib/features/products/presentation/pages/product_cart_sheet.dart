import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kawula_pos/features/offline/domain/services/offline_network_status_controller.dart';
import 'package:kawula_pos/features/offline/domain/services/offline_sales_mode_controller.dart';
import 'package:kawula_pos/features/outlets/presentation/bloc/outlets_cubit.dart';
import 'package:kawula_pos/features/products/presentation/bloc/cart_cubit.dart';
import 'package:kawula_pos/features/products/presentation/widgets/product_cart_sheet_content.dart';
import 'package:kawula_pos/features/products/presentation/widgets/product_cart_sheet_fields.dart';
import 'package:kawula_pos/features/shifts/domain/entities/active_shift.dart';
import 'package:kawula_pos/features/transactions/domain/entities/checkout.dart';
import 'package:kawula_pos/features/transactions/domain/repositories/checkout_repository.dart';
import 'package:kawula_pos/features/transactions/presentation/bloc/checkout_cubit.dart';
import 'package:kawula_pos/features/transactions/presentation/pages/checkout_page.dart';

class ProductCartSheet extends StatefulWidget {
  const ProductCartSheet({
    super.key,
    required this.checkoutRepository,
    required this.activeShift,
    required this.salesModeController,
    required this.outletsCubit,
    this.networkStatusController,
    this.onCheckoutReturn,
    this.onTransactionSuccess,
  });

  final CheckoutRepository checkoutRepository;
  final ActiveShift activeShift;
  final OfflineSalesModeController salesModeController;
  final OfflineNetworkStatusController? networkStatusController;
  final OutletsCubit? outletsCubit;
  final VoidCallback? onCheckoutReturn;
  final VoidCallback? onTransactionSuccess;

  @override
  State<ProductCartSheet> createState() => _ProductCartSheetState();
}

class _ProductCartSheetState extends State<ProductCartSheet> {
  late Future<CheckoutSettings> _settingsFuture;

  @override
  void initState() {
    super.initState();
    _settingsFuture = widget.checkoutRepository.getSettings();
  }

  @override
  void didUpdateWidget(ProductCartSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.checkoutRepository != widget.checkoutRepository) {
      _settingsFuture = widget.checkoutRepository.getSettings();
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<CheckoutSettings>(
    future: _settingsFuture,
    builder: (context, settingsSnapshot) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.8,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) => ProductCartSheetContent(
        checkoutRepository: widget.checkoutRepository,
        activeShift: widget.activeShift,
        salesModeController: widget.salesModeController,
        networkStatusController: widget.networkStatusController,
        outletsCubit: widget.outletsCubit,
        settingsSnapshot: settingsSnapshot,
        scrollController: scrollController,
        onClearCart: () => _confirmClear(context),
        onEditNotes: (selectionKey, notes) =>
            _editNotes(context, selectionKey, notes),
        onCheckout: (settings) => _openCheckout(context, settings),
      ),
    ),
  );

  Future<void> _confirmClear(BuildContext context) async {
    final clear = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kosongkan keranjang?'),
        content: const Text('Semua produk di keranjang akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Kosongkan'),
          ),
        ],
      ),
    );
    if (clear == true && context.mounted) {
      context.read<CartCubit>().clear();
    }
  }

  Future<void> _editNotes(
    BuildContext context,
    String selectionKey,
    String currentNotes,
  ) async {
    final notes = await showDialog<String>(
      context: context,
      builder: (_) => CartNotesDialog(initialNotes: currentNotes),
    );
    if (notes != null && context.mounted) {
      context.read<CartCubit>().updateNotes(selectionKey, notes);
    }
  }

  void _openCheckout(BuildContext context, CheckoutSettings? settings) {
    final navigator = Navigator.of(context);
    final cartCubit = context.read<CartCubit>();
    final checkoutCubit = CheckoutCubit(widget.checkoutRepository);
    navigator.pop();
    navigator
        .push<void>(
          MaterialPageRoute<void>(
            builder: (_) => BlocProvider.value(
              value: checkoutCubit,
              child: BlocProvider.value(
                value: cartCubit,
                child: CheckoutPage(
                  outletId: widget.activeShift.outletId,
                  onTransactionSuccess: widget.onTransactionSuccess,
                ),
              ),
            ),
          ),
        )
        .then((_) async {
          await checkoutCubit.close();
          widget.onCheckoutReturn?.call();
        });
    checkoutCubit.load(settings: settings);
  }
}
