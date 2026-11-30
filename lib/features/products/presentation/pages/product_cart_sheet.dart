import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kawula_pos/features/printer/domain/services/printer_service.dart';
import 'package:kawula_pos/features/printer/presentation/pages/printer_settings_page.dart';
import 'package:kawula_pos/features/offline/domain/services/offline_network_status_controller.dart';
import 'package:kawula_pos/features/offline/domain/services/offline_sales_cache_status.dart';
import 'package:kawula_pos/features/offline/domain/services/offline_sales_mode_controller.dart';
import 'package:kawula_pos/features/outlets/presentation/bloc/outlets_cubit.dart';
import 'package:kawula_pos/features/products/domain/entities/cart_item.dart';
import 'package:kawula_pos/features/products/presentation/bloc/cart_cubit.dart';
import 'package:kawula_pos/features/products/presentation/bloc/cart_state.dart';
import 'package:kawula_pos/features/products/presentation/pages/product_variant_dialog.dart';
import 'package:kawula_pos/features/products/presentation/widgets/product_cart_sheet_content.dart';
import 'package:kawula_pos/features/products/presentation/widgets/product_cart_sheet_fields.dart';
import 'package:kawula_pos/features/shifts/domain/entities/active_shift.dart';
import 'package:kawula_pos/features/transactions/application/open_bill_replacement_service.dart';
import 'package:kawula_pos/features/transactions/domain/entities/checkout.dart';
import 'package:kawula_pos/features/transactions/domain/repositories/checkout_repository.dart';
import 'package:kawula_pos/features/transactions/presentation/bloc/checkout_cubit.dart';
import 'package:kawula_pos/features/transactions/presentation/pages/checkout_page.dart';
import 'package:kawula_pos/features/transactions/presentation/services/order_ticket_pdf.dart';
import 'package:kawula_pos/features/transactions/presentation/services/order_ticket_print_service.dart';
import 'package:kawula_pos/framework/core/network/network_error_handler.dart';

class ProductCartSheet extends StatefulWidget {
  const ProductCartSheet({
    super.key,
    required this.checkoutRepository,
    required this.activeShift,
    required this.salesModeController,
    this.offlineSalesCacheStatus,
    this.offlineSalesCacheError,
    required this.outletsCubit,
    this.orderNumberForTable,
    this.networkStatusController,
    this.onCheckoutReturn,
    this.onTransactionSuccess,
    this.onOpenBillChanged,
  });

  final CheckoutRepository checkoutRepository;
  final ActiveShift activeShift;
  final OfflineSalesModeController salesModeController;
  final OfflineSalesCacheStatus? offlineSalesCacheStatus;
  final String? offlineSalesCacheError;
  final OfflineNetworkStatusController? networkStatusController;
  final OutletsCubit? outletsCubit;
  final int? Function(String tableNumber, {String? replacingTransactionId})?
  orderNumberForTable;
  final VoidCallback? onCheckoutReturn;
  final VoidCallback? onTransactionSuccess;
  final Future<void> Function()? onOpenBillChanged;

  @override
  State<ProductCartSheet> createState() => _ProductCartSheetState();
}

class _ProductCartSheetState extends State<ProductCartSheet> {
  late Future<CheckoutSettings> _settingsFuture;
  bool _isSavingOpenBill = false;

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
        offlineSalesCacheStatus: widget.offlineSalesCacheStatus,
        offlineSalesCacheError: widget.offlineSalesCacheError,
        networkStatusController: widget.networkStatusController,
        outletsCubit: widget.outletsCubit,
        settingsSnapshot: settingsSnapshot,
        scrollController: scrollController,
        onClearCart: () => _confirmClear(context),
        onEditNotes: (selectionKey, notes) =>
            _editNotes(context, selectionKey, notes),
        onEditVariants: (item) => _editVariants(context, item),
        onCheckout: (settings) => _openCheckout(context, settings),
        onSaveOpenBill: _saveOpenBill,
        isSavingOpenBill: _isSavingOpenBill,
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

  Future<void> _editVariants(BuildContext context, CartItem item) async {
    final selected = await showProductVariantDialog(
      context,
      item.product,
      initialSelections: item.selectedVariants,
    );
    if (selected == null || !context.mounted) return;
    final message = context.read<CartCubit>().updateVariants(
      item.selectionKey,
      selected,
    );
    if (message != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _saveOpenBill(
    CartState cart,
    CheckoutAmountBreakdown amounts,
  ) async {
    if (_isSavingOpenBill) return;
    final transactionId = cart.editingOpenBillId;
    final orderNumber = _orderNumberForTable(
      cart.tableNumber,
      replacingTransactionId: transactionId,
    );
    final outletId = cart.selectedOutletId;
    if (transactionId == null || transactionId.startsWith('OFF-')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Open Bill offline tidak dapat disimpan ke server.'),
        ),
      );
      return;
    }
    if (outletId == null || outletId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Outlet Open Bill tidak tersedia.')),
      );
      return;
    }

    setState(() => _isSavingOpenBill = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final original = await widget.checkoutRepository.getTransaction(
        transactionId,
      );
      if (!mounted) return;
      if (!original.isPending) {
        throw const OpenBillReplacementException(
          'Open Bill sudah tidak berstatus pending.',
        );
      }
      final result = await OpenBillReplacementService(widget.checkoutRepository)
          .replace(
            original: original,
            outletId: outletId,
            items: cart.items,
            estimatedTotal: amounts.totalAmount,
            serviceCharge: amounts.serviceCharge,
            memberId: cart.selectedMember?.id ?? cart.selectedMemberId,
            tableNumber: cart.tableNumber,
            notes: cart.receiptNotes,
          );
      if (!mounted) return;
      await widget.onOpenBillChanged?.call();
      if (!mounted) return;

      switch (result.status) {
        case OpenBillReplacementStatus.completed:
          OrderTicketData? ticket;
          String? ticketError;
          try {
            final settings = await _settingsFuture;
            ticket = OrderTicketData.forCompletedReplacement(
              result: result,
              cart: cart,
              storeName: settings.storeName,
              cashierName: original.cashierName,
              orderNumber: orderNumber,
            );
          } catch (error) {
            ticketError = error is FormatException
                ? error.message.toString()
                : userFacingErrorMessage(error);
          }
          if (!mounted) return;
          context.read<CartCubit>().clear();
          final navigator = Navigator.of(context);
          navigator.pop();
          widget.onTransactionSuccess?.call();
          var isPrintingTicket = false;
          messenger.showSnackBar(
            SnackBar(
              content: const Text('Open Bill berhasil diperbarui.'),
              action: ticket == null
                  ? null
                  : SnackBarAction(
                      label: 'CETAK TIKET',
                      onPressed: () {
                        if (isPrintingTicket || !navigator.mounted) return;
                        isPrintingTicket = true;
                        unawaited(() async {
                          try {
                            final printerService =
                                defaultTargetPlatform == TargetPlatform.android
                                ? navigator.context.read<PrinterService>()
                                : null;
                            if (printerService != null &&
                                await printerService.getSelectedPrinter() ==
                                    null) {
                              if (!navigator.mounted) return;
                              await openPrinterSettings(
                                navigator.context,
                                printerService: printerService,
                                initialMessage: 'Pilih printer Bluetooth sebelum mencetak tiket.',
                              );
                              return;
                            }
                            if (!navigator.mounted) return;
                            await OrderTicketPrintService(
                              printerService: printerService,
                            ).confirmAndPrint(navigator.context, ticket!);
                          } catch (error) {
                            if (!navigator.mounted) return;
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(userFacingErrorMessage(error)),
                              ),
                            );
                          } finally {
                            isPrintingTicket = false;
                          }
                        }());
                      },
                    ),
            ),
          );
          if (ticketError != null) {
            messenger.showSnackBar(
              SnackBar(content: Text('Tiket tidak dapat dibuat. $ticketError')),
            );
          } else if (ticket == null && orderNumber == null) {
            messenger.showSnackBar(
              const SnackBar(
                content: Text(
                  'Open Bill berhasil diperbarui, tetapi nomor urutan meja belum tersedia sehingga tiket tidak dicetak.',
                ),
              ),
            );
          }
          break;
        case OpenBillReplacementStatus.originalCancelFailedReplacementCancelled:
          messenger.showSnackBar(
            const SnackBar(
              content: Text(
                'Open Bill baru berhasil dibuat, tetapi Open Bill lama gagal dibatalkan. '
                'Transaksi baru sudah dibatalkan; daftar telah dimuat ulang.',
              ),
              duration: Duration(seconds: 6),
            ),
          );
          break;
        case OpenBillReplacementStatus.originalAndReplacementMayRemain:
          messenger.showSnackBar(
            const SnackBar(
              content: Text(
                'Pembatalan Open Bill lama dan kompensasi gagal. '
                'Kedua transaksi mungkin masih aktif; periksa daftar Open Bill yang telah dimuat ulang.',
              ),
              duration: Duration(seconds: 8),
            ),
          );
          break;
      }
    } catch (error) {
      await widget.onOpenBillChanged?.call();
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Perubahan Open Bill tidak dapat dipastikan. '
            'Daftar telah dimuat ulang. ${userFacingErrorMessage(error)}',
          ),
          duration: const Duration(seconds: 7),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSavingOpenBill = false);
    }
  }

  void _openCheckout(BuildContext context, CheckoutSettings? settings) {
    final navigator = Navigator.of(context);
    final cartCubit = context.read<CartCubit>();
    final cart = cartCubit.state;
    final openBillOrderNumber = _orderNumberForTable(cart.tableNumber);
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
                  outletId: cart.selectedOutletId,
                  openBillOrderNumber: openBillOrderNumber,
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

  int? _orderNumberForTable(
    String tableNumber, {
    String? replacingTransactionId,
  }) =>
      widget.orderNumberForTable?.call(
        tableNumber,
        replacingTransactionId: replacingTransactionId,
      ) ??
      (tableNumber.trim().isEmpty ? 1 : null);
}
