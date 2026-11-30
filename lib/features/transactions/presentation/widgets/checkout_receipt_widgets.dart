// Flutter imports:
import 'package:flutter/material.dart';
// Project imports:
import 'package:kawula_pos/features/transactions/domain/entities/checkout.dart';
import 'package:kawula_pos/features/transactions/presentation/models/transaction_receipt_data.dart';
import 'package:kawula_pos/features/transactions/presentation/pages/checkout_page.dart';
import 'package:kawula_pos/features/transactions/presentation/widgets/checkout_receipt_actions.dart';
import 'package:kawula_pos/features/transactions/presentation/widgets/transaction_receipt_card.dart';

extension CheckoutReceiptWidgets on CheckoutPageState {
  Widget completed(CheckoutResult result, CheckoutSettings settings) {
    final isPending =
        result.isOpenBill || result.status.toLowerCase() == 'pending';
    final needsAttention = isPending || result.isOffline;
    final theme = Theme.of(context);
    final receipt = TransactionReceiptData.fromCheckout(
      result: result,
      settings: settings,
      memberName: result.memberName,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: needsAttention
                  ? theme.colorScheme.tertiaryContainer
                  : const Color(0xFFE8F5EE),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                Icon(
                  needsAttention
                      ? Icons.pending_actions_outlined
                      : Icons.check_circle_outline,
                  size: 40,
                  color: isPending
                      ? theme.colorScheme.onTertiaryContainer
                      : const Color(0xFF16834A),
                ),
                const SizedBox(height: 8),
                Text(
                  result.isOffline
                      ? result.status == 'needs_reconciliation'
                            ? 'Status transaksi belum dapat dipastikan'
                            : isPending
                            ? 'Open Bill offline tersimpan'
                            : 'Transaksi tersimpan di perangkat'
                      : isPending
                      ? 'Open bill berhasil dibuat'
                      : 'Pembayaran berhasil',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  result.isOffline
                      ? result.status == 'needs_reconciliation'
                            ? 'Status transaksi belum pasti. Jangan ulangi transaksi.'
                            : 'BELUM TERKIRIM — transaksi masih tersimpan di perangkat'
                      : isPending
                      ? 'Transaksi ini belum lunas'
                      : 'Transaksi berhasil dicatat',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TransactionReceiptCard(receipt: receipt),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const ValueKey('receipt-print-ticket'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: isReceiptPrintActionRunning
                ? null
                : () => printOrderTicket(result, settings),
            icon:
                isPrintingReceiptAction(CheckoutReceiptPrintAction.orderTicket)
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.receipt_long_outlined),
            label: Text(
              isPrintingReceiptAction(CheckoutReceiptPrintAction.orderTicket)
                  ? 'Menyiapkan tiket...'
                  : 'Print Tiket Pesanan',
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const ValueKey('receipt-share'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: () => shareReceipt(receipt),
            icon: const Icon(Icons.share_outlined),
            label: const Text('Bagikan struk'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const ValueKey('receipt-print'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: isReceiptPrintActionRunning
                ? null
                : () => printReceipt(receipt),
            icon:
                isPrintingReceiptAction(
                  CheckoutReceiptPrintAction.customerReceipt,
                )
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.print_outlined),
            label: Text(
              isPrintingReceiptAction(
                    CheckoutReceiptPrintAction.customerReceipt,
                  )
                  ? 'Menyiapkan struk...'
                  : 'Cetak struk',
            ),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            key: const ValueKey('receipt-back-to-catalog'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back),
            label: const Text('Kembali ke katalog'),
          ),
        ],
      ),
    );
  }
}
