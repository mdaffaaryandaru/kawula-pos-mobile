import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:kawula_pos/features/printer/domain/exceptions/printer_exception.dart';
import 'package:kawula_pos/features/printer/domain/services/printer_service.dart';
import 'package:kawula_pos/features/transactions/presentation/services/esc_pos_order_ticket_builder.dart';
import 'package:kawula_pos/features/transactions/presentation/services/order_ticket_pdf.dart';
import 'package:kawula_pos/framework/core/network/network_error_handler.dart';
import 'package:printing/printing.dart';

typedef OrderTicketLayoutPrinter = Future<bool?> Function({
  required String name,
  required LayoutCallback onLayout,
});

class OrderTicketPrintService {
  OrderTicketPrintService({
    OrderTicketLayoutPrinter? layoutPrinter,
    this.printerService,
  }) : _layoutPrinter = layoutPrinter ?? _printWithPlatform,
       _ticketBuilder = EscPosOrderTicketBuilder();

  final OrderTicketLayoutPrinter _layoutPrinter;
  final PrinterService? printerService;
  final EscPosOrderTicketBuilder _ticketBuilder;

  Future<bool> confirmAndPrint(
    BuildContext context,
    OrderTicketData ticket,
  ) async {
    var isPrinting = false;
    String? errorMessage;
    final printed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => PopScope(
          canPop: !isPrinting,
          child: AlertDialog(
            title: Text(
              ticket.isAdditional
                  ? 'Cetak Tiket Pesanan Tambahan?'
                  : 'Cetak Tiket Pesanan?',
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ticket.isAdditional
                      ? 'Item tambahan akan dicetak untuk dapur/bar.'
                      : 'Item pesanan akan dicetak untuk dapur/bar.',
                ),
                if (errorMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    errorMessage!,
                    style: TextStyle(
                      color: Theme.of(dialogContext).colorScheme.error,
                    ),
                  ),
                ],
                if (isPrinting) ...[
                  const SizedBox(height: 16),
                  const Center(child: CircularProgressIndicator()),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: isPrinting
                    ? null
                    : () => Navigator.of(dialogContext).pop(false),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: isPrinting
                    ? null
                    : () async {
                        setDialogState(() {
                          isPrinting = true;
                          errorMessage = null;
                        });
                        try {
                          final didPrint =
                              defaultTargetPlatform == TargetPlatform.android
                              ? await _printWithBluetooth(ticket)
                              : await _layoutPrinter(
                                  name:
                                      'tiket-pesanan-${ticket.orderNumber}.pdf',
                                  onLayout: (_) async =>
                                      (await buildOrderTicketPdf(ticket))
                                          .save(),
                                );
                          if (dialogContext.mounted) {
                            Navigator.of(dialogContext).pop(didPrint == true);
                          }
                        } catch (error) {
                          if (dialogContext.mounted) {
                            setDialogState(() {
                              isPrinting = false;
                              errorMessage = error is PrinterException
                                  ? error.message
                                  : userFacingErrorMessage(error);
                            });
                          }
                        }
                      },
                child: Text(isPrinting ? 'Mencetak...' : 'Cetak'),
              ),
            ],
          ),
        ),
      ),
    );
    return printed ?? false;
  }

  Future<bool> _printWithBluetooth(OrderTicketData ticket) async {
    final service = printerService;
    if (service == null) {
      throw StateError('Bluetooth printer service is not configured.');
    }
    await service.printBytes(await _ticketBuilder.build(ticket));
    return true;
  }

  static Future<bool?> _printWithPlatform({
    required String name,
    required LayoutCallback onLayout,
  }) => Printing.layoutPdf(name: name, onLayout: onLayout);
}
