import 'package:kawula_pos/features/products/presentation/pages/product_formatters.dart';
import 'package:kawula_pos/features/transactions/presentation/models/transaction_receipt_data.dart';
import 'package:kawula_pos/framework/core/formatters/date_formatter.dart';

const int receiptWidth = 32;

String centerText(String text, {int width = receiptWidth}) =>
    wrapText(text, width: width)
        .map((line) {
          final left = ((width - line.runes.length) ~/ 2).clamp(0, width);
          return '${' ' * left}$line';
        })
        .join('\n');

String padRow(String label, String value, {int width = receiptWidth}) {
  final labelLength = label.runes.length;
  final valueLength = value.runes.length;
  if (labelLength + valueLength + 1 <= width) {
    final spaces = (width - labelLength - valueLength).clamp(1, width);
    return '$label${' ' * spaces}$value';
  }

  final lines = <String>[];
  if (label.trim().isNotEmpty) lines.addAll(wrapText(label, width: width));
  for (final line in wrapText(value, width: width)) {
    final length = line.runes.length;
    lines.add('${' ' * (width - length)}$line');
  }
  return lines.join('\n');
}

String separator([String character = '-', int width = receiptWidth]) =>
    character * width;

List<String> wrapText(String text, {int width = receiptWidth}) {
  if (width <= 0) throw ArgumentError.value(width, 'width');
  final words = text.split(RegExp(r'\s+')).where((word) => word.isNotEmpty);
  final lines = <String>[];
  var current = '';

  for (final word in words) {
    var remaining = word;
    while (remaining.runes.length > width) {
      if (current.isNotEmpty) {
        lines.add(current);
        current = '';
      }
      final runes = remaining.runes.toList(growable: false);
      lines.add(String.fromCharCodes(runes.take(width)));
      remaining = String.fromCharCodes(runes.skip(width));
    }
    if (remaining.isEmpty) continue;
    if (current.isEmpty) {
      current = remaining;
    } else if (current.runes.length + 1 + remaining.runes.length <= width) {
      current = '$current $remaining';
    } else {
      lines.add(current);
      current = remaining;
    }
  }

  if (current.isNotEmpty) lines.add(current);
  return lines.isEmpty ? [''] : lines;
}

String buildReceiptText(TransactionReceiptData receipt) {
  final lines = <String>[];
  final storeName = receipt.storeName.isEmpty
      ? 'KAWULA POS'
      : receipt.storeName.toUpperCase();
  lines.add(centerText(storeName));
  for (final addressLine in receipt.address.split('\n')) {
    final address = addressLine.trim();
    if (address.isNotEmpty) lines.add(centerText(address));
  }
  lines.add(separator());

  if (receipt.outletName.trim().isNotEmpty) {
    lines.add(padRow('Outlet', receipt.outletName.trim()));
  }
  lines.add(padRow('Waktu', _formatReceiptDate(receipt.createdAt)));
  lines.add(
    padRow('No. Trx', '#${_shortTransactionId(receipt.transactionId)}'),
  );
  if (receipt.cashierName.trim().isNotEmpty) {
    lines.add(padRow('Kasir', receipt.cashierName.trim()));
  }
  if (receipt.tableNumber.trim().isNotEmpty) {
    lines.add(padRow('Meja', receipt.tableNumber.trim()));
  }
  if (receipt.memberName.trim().isNotEmpty) {
    lines.add(padRow('Pelanggan', receipt.memberName.trim()));
  }
  lines.add(separator());

  for (final item in receipt.items) {
    lines.addAll(wrapText(item.productName));
    for (final variant in item.variants) {
      final value = variant.optionName.trim().isEmpty
          ? variant.groupName.trim()
          : variant.optionName.trim();
      if (value.isNotEmpty) {
        lines.addAll(wrapText('  $value'));
      }
    }
    if (item.notes.trim().isNotEmpty) {
      lines.addAll(wrapText('  * ${item.notes.trim()}'));
    }
    final quantityAndPrice =
        '  ${item.quantity} x ${_formatReceiptMoney(item.price)}';
    final lineTotal = _formatReceiptMoney(item.price * item.quantity);
    lines.add(padRow(quantityAndPrice, lineTotal));
  }
  lines.add(separator());

  if (receipt.subtotal != null) {
    lines.add(padRow('Subtotal', _formatReceiptMoney(receipt.subtotal!)));
  }
  if (receipt.discountAmount != null && receipt.discountAmount! > 0) {
    lines.add(
      padRow('Diskon', '-${_formatReceiptMoney(receipt.discountAmount!)}'),
    );
  }
  if (receipt.taxAmount != null && receipt.taxAmount! > 0) {
    lines.add(padRow('PPN', _formatReceiptMoney(receipt.taxAmount!)));
  }
  if (receipt.serviceCharge != null && receipt.serviceCharge! > 0) {
    lines.add(padRow('Layanan', _formatReceiptMoney(receipt.serviceCharge!)));
  }
  lines.add(separator('='));
  lines.add(padRow('TOTAL', 'Rp ${_formatReceiptMoney(receipt.totalAmount)}'));

  final unpaid = receipt.isPending && receipt.paidAmount <= 0;
  final paidValue = unpaid
      ? 'Belum dibayar'
      : 'Rp ${_formatReceiptMoney(receipt.paidAmount > 0 ? receipt.paidAmount : receipt.totalAmount)}';
  lines.add(padRow('Bayar (${receipt.paymentMethod})', paidValue));
  if (receipt.changeAmount > 0) {
    lines.add(
      padRow('Kembali', 'Rp ${_formatReceiptMoney(receipt.changeAmount)}'),
    );
  }
  lines.add(separator());

  if (receipt.notes.trim().isNotEmpty) {
    lines.add('Catatan:');
    for (final note in receipt.notes.trim().split('\n')) {
      lines.addAll(wrapText(note.trim()));
    }
    lines.add(separator());
  }
  lines
    ..add(centerText('Terima Kasih'))
    ..add(centerText('Silakan datang kembali'))
    ..add('')
    ..add('')
    ..add('')
    ..add('');
  return lines.join('\n');
}

String _shortTransactionId(String id) => id.length <= 6
    ? id.toUpperCase()
    : id.substring(id.length - 6).toUpperCase();

String _formatReceiptDate(DateTime? date) => date == null
    ? 'Tidak tersedia'
    : DateFormatter.formatDateTime(date.toLocal());

String _formatReceiptMoney(num amount) =>
    formatRupiah(amount.abs()).replaceFirst(RegExp(r'^-?\s*Rp\s*'), '');
