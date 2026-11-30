import 'package:kawula_pos/features/products/presentation/bloc/cart_state.dart';
import 'package:kawula_pos/features/transactions/application/open_bill_replacement_service.dart';
import 'package:kawula_pos/features/transactions/domain/entities/checkout.dart';
import 'package:kawula_pos/features/transactions/presentation/services/receipt_text_builder.dart';
import 'package:kawula_pos/framework/core/formatters/date_formatter.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

const _ticketColumns = 32;
const _ticketPageFormat = PdfPageFormat(
  58 * PdfPageFormat.mm,
  200 * PdfPageFormat.mm,
);

class OrderTicketItem {
  const OrderTicketItem({
    required this.productName,
    required this.quantity,
    this.variants = const [],
    this.notes = '',
  });

  final String productName;
  final int quantity;
  final List<String> variants;
  final String notes;
}

class OrderTicketData {
  const OrderTicketData({
    required this.storeName,
    required this.orderedAt,
    required this.orderNumber,
    required this.items,
    this.outletName = '',
    this.tableNumber = '',
    this.cashierName = '',
    this.isAdditional = false,
  });

  final String storeName;
  final DateTime orderedAt;
  final int orderNumber;
  final List<OrderTicketItem> items;
  final String outletName;
  final String tableNumber;
  final String cashierName;
  final bool isAdditional;

  static String? unavailableReason({
    required CheckoutResult result,
    required int? orderNumber,
  }) {
    final status = result.status.toLowerCase();
    final paymentMethod = result.paymentMethod.trim().toUpperCase();
    final isOnlinePaidSale =
        !result.isOffline &&
        status == 'completed' &&
        !result.isOpenBill &&
        paymentMethod.isNotEmpty &&
        paymentMethod != 'OPEN_BILL';
    final isOnlineOpenBill =
        !result.isOffline &&
        status == 'pending' &&
        result.isOpenBill &&
        paymentMethod == 'OPEN_BILL';
    final isOfflinePendingSync = result.isOffline && status == 'pending_sync';
    final isOfflineOpenBill =
        isOfflinePendingSync &&
        result.isOpenBill &&
        paymentMethod == 'OPEN_BILL';
    final isLegacyOfflineOpenBill =
        result.isOffline &&
        status == 'offline_open_bill' &&
        paymentMethod == 'OPEN_BILL';
    final isOfflinePaidSale =
        isOfflinePendingSync &&
        !result.isOpenBill &&
        paymentMethod.isNotEmpty &&
        paymentMethod != 'OPEN_BILL' &&
        result.paidAmount >= result.totalAmount;
    if (result.id.isEmpty || result.isOffline != result.id.startsWith('OFF-')) {
      return 'Identitas transaksi tidak lengkap sehingga tiket tidak dapat dibuat.';
    }
    if (!isOnlinePaidSale &&
        !isOnlineOpenBill &&
        !isOfflineOpenBill &&
        !isLegacyOfflineOpenBill &&
        !isOfflinePaidSale) {
      return 'Status transaksi belum memenuhi syarat untuk mencetak tiket.';
    }
    if (result.items.isEmpty) {
      return 'Rincian produk transaksi tidak tersedia untuk tiket.';
    }
    if (result.createdAt == null) {
      return 'Waktu transaksi tidak tersedia untuk tiket.';
    }
    if (result.outletName.trim().isEmpty) {
      return 'Informasi outlet tidak tersedia untuk tiket.';
    }
    if (orderNumber == null || orderNumber <= 0) {
      return 'Nomor urutan pesanan belum tersedia untuk tiket.';
    }
    for (final item in result.items) {
      if (item.productName.trim().isEmpty || item.quantity <= 0) {
        return 'Rincian produk transaksi tidak lengkap untuk tiket.';
      }
      if (item.selectedVariants.any(
        (variant) =>
            variant.groupName.trim().isEmpty ||
            variant.optionName.trim().isEmpty,
      )) {
        return 'Informasi varian produk tidak lengkap untuk tiket.';
      }
    }
    return null;
  }

  static OrderTicketData? forCompletedCheckout({
    required CheckoutResult result,
    required CheckoutSettings settings,
    required int? orderNumber,
  }) {
    if (unavailableReason(result: result, orderNumber: orderNumber) != null ||
        orderNumber == null) {
      return null;
    }

    return _fromCheckoutResult(
      result: result,
      storeName: settings.storeName,
      orderNumber: orderNumber,
    );
  }

  static OrderTicketData? forCompletedReplacement({
    required OpenBillReplacementResult result,
    required CartState cart,
    required String storeName,
    required String cashierName,
    required int? orderNumber,
  }) {
    final replacement = result.replacement;
    if (result.status != OpenBillReplacementStatus.completed ||
        replacement.id.isEmpty ||
        replacement.id.startsWith('OFF-') ||
        replacement.status.toLowerCase() != 'pending' ||
        replacement.paymentMethod.toUpperCase() != 'OPEN_BILL' ||
        orderNumber == null) {
      return null;
    }

    final ticket = _fromCart(
      cart: cart,
      storeName: storeName,
      orderedAt: replacement.createdAt ?? DateTime.now(),
      orderNumber: orderNumber,
      tableNumber: cart.tableNumber,
      cashierName: replacement.cashierName.isNotEmpty
          ? replacement.cashierName
          : cashierName,
      isAdditional: true,
    );
    return ticket.items.isEmpty ? null : ticket;
  }

  static OrderTicketData _fromCheckoutResult({
    required CheckoutResult result,
    required String storeName,
    required int orderNumber,
  }) {
    final items = <OrderTicketItem>[];
    for (final item in result.items) {
      final productName = item.productName.trim();
      if (productName.isEmpty) {
        throw const FormatException(
          'Nama produk tidak tersedia untuk membuat tiket pesanan.',
        );
      }
      items.add(
        OrderTicketItem(
          productName: productName,
          quantity: item.quantity,
          variants: [
            for (final variant in item.selectedVariants)
              if (variant.optionName.trim().isNotEmpty)
                variant.optionName.trim(),
          ],
          notes: item.notes.trim(),
        ),
      );
    }

    return OrderTicketData(
      storeName: storeName.trim(),
      orderedAt: result.createdAt!,
      orderNumber: orderNumber,
      items: List.unmodifiable(items),
      outletName: result.outletName.trim(),
      tableNumber: result.tableNumber.trim(),
      cashierName: result.cashierName.trim(),
    );
  }

  static OrderTicketData _fromCart({
    required CartState cart,
    required String storeName,
    required DateTime orderedAt,
    required int orderNumber,
    required String tableNumber,
    required String cashierName,
    bool isAdditional = false,
  }) {
    final items = <OrderTicketItem>[];
    for (final item in cart.items) {
      final quantity = isAdditional
          ? item.quantity -
                (cart.openBillBaselineQuantities[item.selectionKey] ?? 0)
          : item.quantity;
      if (quantity <= 0) continue;
      final productName = item.product.name.trim();
      if (productName.isEmpty) {
        throw const FormatException(
          'Nama produk tidak tersedia untuk membuat tiket pesanan.',
        );
      }
      items.add(
        OrderTicketItem(
          productName: productName,
          quantity: quantity,
          variants: [
            for (final variant in item.selectedVariants)
              if (variant.optionName.trim().isNotEmpty)
                variant.optionName.trim(),
          ],
          notes: item.notes.trim(),
        ),
      );
    }

    return OrderTicketData(
      storeName: storeName.trim(),
      orderedAt: orderedAt,
      orderNumber: orderNumber,
      items: List.unmodifiable(items),
      tableNumber: tableNumber.trim(),
      cashierName: cashierName.trim(),
      isAdditional: isAdditional,
    );
  }
}

int? nextOpenBillOrderNumber({
  required Iterable<TransactionRecord> activeOpenBills,
  required String tableNumber,
  String? replacingTransactionId,
}) {
  final normalizedTable = tableNumber.trim();
  if (normalizedTable.isEmpty) return 1;

  return activeOpenBills
          .where(
            (transaction) =>
                transaction.id != replacingTransactionId &&
                transaction.isPending &&
                transaction.paymentMethod.toUpperCase() == 'OPEN_BILL' &&
                transaction.tableNumber.trim() == normalizedTable,
          )
          .length +
      1;
}

String buildOrderTicketText(OrderTicketData ticket) {
  final lines = <String>[
    centerText('TIKET PESANAN'),
    centerText(
      ticket.storeName.isEmpty ? 'KAWULA POS' : ticket.storeName.toUpperCase(),
    ),
    separator(),
    if (ticket.outletName.isNotEmpty) padRow('Outlet', ticket.outletName),
    padRow('Waktu', DateFormatter.formatDateTime(ticket.orderedAt.toLocal())),
    if (ticket.tableNumber.isNotEmpty) padRow('Meja', ticket.tableNumber),
    padRow(
      'Pesanan',
      '#${ticket.orderNumber}${ticket.isAdditional ? ' (tambahan)' : ''}',
    ),
    if (ticket.cashierName.isNotEmpty) padRow('Kasir', ticket.cashierName),
    separator(),
  ];

  for (final item in ticket.items) {
    lines.addAll(wrapText(item.productName));
    if (item.variants.isNotEmpty) {
      lines.addAll(_wrapTextIndented(item.variants.join(', ')));
    }
    if (item.notes.isNotEmpty) {
      lines.addAll(_wrapTextIndented('* ${item.notes}'));
    }
    lines.add(padRow('Qty', item.quantity.toString()));
    lines.add('');
  }

  if (lines.last.isEmpty) lines.removeLast();
  lines
    ..add(separator())
    ..add(centerText('DAPUR / BAR'))
    ..add('')
    ..add('')
    ..add('');
  return lines.join('\n');
}

Future<pw.Document> buildOrderTicketPdf(OrderTicketData ticket) async {
  final document = pw.Document();
  final font = pw.Font.courier();
  final boldFont = pw.Font.courierBold();
  final textLines = buildOrderTicketText(ticket).split('\n');
  document.addPage(
    pw.MultiPage(
      pageFormat: _ticketPageFormat,
      margin: const pw.EdgeInsets.symmetric(horizontal: 3 * PdfPageFormat.mm),
      build: (context) => [
        for (var index = 0; index < textLines.length; index++)
          pw.Text(
            textLines[index],
            style: pw.TextStyle(
              font: index == 0 || index == 1 || index == textLines.length - 1
                  ? boldFont
                  : font,
              fontSize: 7,
            ),
          ),
      ],
    ),
  );
  return document;
}

List<String> _wrapTextIndented(String value) => wrapText(
  value,
  width: _ticketColumns - 2,
).map((line) => '  $line').toList(growable: false);
