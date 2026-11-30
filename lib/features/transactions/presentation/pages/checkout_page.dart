// Flutter imports:
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

// Project imports:
import 'package:kawula_pos/features/products/presentation/bloc/cart_cubit.dart';
import 'package:kawula_pos/features/transactions/presentation/bloc/checkout_cubit.dart';
import 'package:kawula_pos/features/transactions/presentation/bloc/checkout_state.dart';
import 'package:kawula_pos/features/transactions/presentation/services/order_ticket_print_service.dart';
import 'package:kawula_pos/features/transactions/presentation/widgets/checkout_form_widgets.dart';
import 'package:kawula_pos/features/transactions/presentation/widgets/checkout_receipt_widgets.dart';
import 'package:kawula_pos/features/transactions/presentation/widgets/checkout_state_widgets.dart';

// Package imports:
import 'package:share_plus/share_plus.dart';

enum CheckoutReceiptPrintAction { orderTicket, customerReceipt }

typedef CheckoutReceiptShareAction = Future<void> Function(
  ShareParams parameters,
);

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({
    super.key,
    required this.outletId,
    this.openBillOrderNumber,
    this.onTransactionSuccess,
    this.orderTicketPrintService,
    this.receiptShareAction,
  });

  final String? outletId;
  final int? openBillOrderNumber;
  final VoidCallback? onTransactionSuccess;
  final OrderTicketPrintService? orderTicketPrintService;
  final CheckoutReceiptShareAction? receiptShareAction;

  @override
  State<CheckoutPage> createState() => CheckoutPageState();
}

class CheckoutPageState extends State<CheckoutPage> {
  final cashController = TextEditingController();
  final pinController = TextEditingController();
  String? selectedMethodCode;
  bool openBill = false;
  String? validationMessage;
  CheckoutReceiptPrintAction? activeReceiptPrintAction;

  bool get isReceiptPrintActionRunning => activeReceiptPrintAction != null;

  bool isPrintingReceiptAction(CheckoutReceiptPrintAction action) =>
      activeReceiptPrintAction == action;

  void updateState(VoidCallback update) {
    if (!mounted) return;
    setState(update);
  }

  Future<void> runReceiptPrintAction(
    CheckoutReceiptPrintAction action,
    Future<void> Function() print,
  ) async {
    if (!mounted || isReceiptPrintActionRunning) return;
    updateState(() => activeReceiptPrintAction = action);
    try {
      await print();
    } finally {
      updateState(() => activeReceiptPrintAction = null);
    }
  }

  @override
  void dispose() {
    cashController.dispose();
    pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CheckoutCubit, CheckoutState>(
      listener: (context, state) {
        if (state is CheckoutCompleted) {
          context.read<CartCubit>().clear();
          widget.onTransactionSuccess?.call();
        }
      },
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.asset(
                    'assets/images/logo.jpg',
                    width: 32,
                    height: 32,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 10),
                const Text('Pembayaran'),
              ],
            ),
          ),
          body: switch (state) {
            CheckoutLoading() => const Center(
              child: CircularProgressIndicator(),
            ),
            CheckoutFailure() => failure(context, state.message),
            CheckoutCompleted() => completed(state.result, state.settings),
            CheckoutReady() => checkoutForm(
              context,
              state.paymentMethods,
              state.settings,
              isSubmitting: false,
              isOffline: state.isOffline,
              errorMessage: state.errorMessage,
            ),
            CheckoutSubmitting() => checkoutForm(
              context,
              state.paymentMethods,
              state.settings,
              isSubmitting: true,
              isOffline: state.isOffline,
            ),
          },
        );
      },
    );
  }
}
