// Flutter imports:
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kawula_pos/features/transactions/domain/entities/checkout.dart';
import 'package:kawula_pos/features/transactions/presentation/models/transaction_receipt_data.dart';
// Project imports:
import 'package:kawula_pos/features/printer/domain/exceptions/printer_exception.dart';
import 'package:kawula_pos/features/printer/domain/services/printer_service.dart';
import 'package:kawula_pos/features/printer/presentation/pages/printer_settings_page.dart';
import 'package:kawula_pos/features/transactions/presentation/pages/checkout_page.dart';
import 'package:kawula_pos/features/transactions/presentation/services/esc_pos_receipt_builder.dart';
import 'package:kawula_pos/features/transactions/presentation/services/order_ticket_pdf.dart';
import 'package:kawula_pos/features/transactions/presentation/services/order_ticket_print_service.dart';
import 'package:kawula_pos/features/transactions/presentation/services/transaction_receipt_pdf.dart';
import 'package:kawula_pos/framework/core/network/network_error_handler.dart';
// Package imports:
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

extension CheckoutReceiptActions on CheckoutPageState {
  Future<void> printOrderTicket(
    CheckoutResult result,
    CheckoutSettings settings,
  ) async {
    await runReceiptPrintAction(
      CheckoutReceiptPrintAction.orderTicket,
      () async {
        try {
          final printerService = defaultTargetPlatform == TargetPlatform.android
              ? context.read<PrinterService>()
              : null;
          if (printerService != null &&
              await printerService.getSelectedPrinter() == null) {
            if (!mounted) return;
            await openPrinterSettings(
              context,
              printerService: printerService,
              initialMessage: 'Pilih printer Bluetooth sebelum mencetak tiket.',
            );
            return;
          }
          final orderNumber = widget.openBillOrderNumber;
          final unavailableReason = OrderTicketData.unavailableReason(
            result: result,
            orderNumber: orderNumber,
          );
          if (unavailableReason != null) {
            if (!mounted) return;
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(unavailableReason)));
            return;
          }

          final ticket = OrderTicketData.forCompletedCheckout(
            result: result,
            settings: settings,
            orderNumber: orderNumber,
          );
          if (ticket == null) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Data transaksi belum lengkap untuk tiket.'),
              ),
            );
            return;
          }
          if (!mounted) return;
          await (widget.orderTicketPrintService ??
                  OrderTicketPrintService(printerService: printerService))
              .confirmAndPrint(context, ticket);
        } catch (error) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(userFacingErrorMessage(error))),
          );
        }
      },
    );
  }

  Future<void> shareReceipt(TransactionReceiptData receipt) async {
    try {
      final parameters = ShareParams(
        subject: receipt.isPending
            ? 'Open bill ${receipt.transactionId}'
            : 'Struk transaksi ${receipt.transactionId}',
        files: [
          XFile.fromData(
            await buildTransactionReceiptPdf(
              receipt,
              logoBytes: await loadTransactionReceiptLogo(receipt),
            ).save(),
            mimeType: 'application/pdf',
            name: 'struk-${receipt.transactionId}.pdf',
          ),
        ],
      );
      final shareAction = widget.receiptShareAction;
      if (shareAction == null) {
        await SharePlus.instance.share(parameters);
      } else {
        await shareAction(parameters);
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(userFacingErrorMessage(error))));
    }
  }

  Future<void> printReceipt(TransactionReceiptData receipt) async {
    await runReceiptPrintAction(
      CheckoutReceiptPrintAction.customerReceipt,
      () async {
        final printerService = defaultTargetPlatform == TargetPlatform.android
            ? context.read<PrinterService>()
            : null;
        try {
          if (printerService != null) {
            await printerService.printBytes(
              await EscPosReceiptBuilder().build(receipt),
            );
          } else {
            final logoBytes = await loadTransactionReceiptLogo(receipt);
            await Printing.layoutPdf(
              name: 'struk-${receipt.transactionId}.pdf',
              onLayout: (_) => buildTransactionReceiptPdf(
                receipt,
                logoBytes: logoBytes,
              ).save(),
            );
          }
        } on PrinterNotSelectedException catch (error) {
          if (printerService == null) rethrow;
          if (!mounted) return;
          await openPrinterSettings(
            context,
            printerService: printerService,
            initialMessage: error.message,
          );
        } catch (error) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(userFacingErrorMessage(error))),
          );
        }
      },
    );
  }
}
