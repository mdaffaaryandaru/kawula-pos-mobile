import 'package:kawula_pos/features/products/domain/entities/cart_item.dart';
import 'package:kawula_pos/features/transactions/domain/entities/checkout.dart';
import 'package:kawula_pos/features/transactions/domain/repositories/checkout_repository.dart';
import 'package:kawula_pos/features/transactions/domain/repositories/server_open_bill_creator.dart';

enum OpenBillReplacementStatus {
  completed,
  originalCancelFailedReplacementCancelled,
  originalAndReplacementMayRemain,
}

class OpenBillReplacementException implements Exception {
  const OpenBillReplacementException(this.message);

  final String message;

  @override
  String toString() => message;
}

class OpenBillReplacementResult {
  const OpenBillReplacementResult({
    required this.status,
    required this.replacement,
    this.originalCancelError,
    this.compensationError,
  });

  final OpenBillReplacementStatus status;
  final CheckoutResult replacement;
  final Object? originalCancelError;
  final Object? compensationError;
}

class OpenBillReplacementService {
  const OpenBillReplacementService(this._checkoutRepository);

  final CheckoutRepository _checkoutRepository;

  Future<OpenBillReplacementResult> replace({
    required TransactionRecord original,
    required String outletId,
    required List<CartItem> items,
    required num estimatedTotal,
    required num serviceCharge,
    String? memberId,
    String? tableNumber,
    String? notes,
  }) async {
    if (original.id.startsWith('OFF-')) {
      throw const OpenBillReplacementException(
        'Open Bill offline tidak dapat diganti melalui server.',
      );
    }
    if (original.status.toLowerCase() != 'pending' ||
        original.paymentMethod.toUpperCase() != 'OPEN_BILL') {
      throw const OpenBillReplacementException(
        'Open Bill sudah tidak berstatus pending.',
      );
    }

    final serverCreator = _checkoutRepository;
    if (serverCreator is! ServerOpenBillCreator) {
      throw const OpenBillReplacementException(
        'Penggantian Open Bill server tidak tersedia.',
      );
    }
    final openBillCreator = serverCreator as ServerOpenBillCreator;

    final replacement = await openBillCreator.createServerOpenBillReplacement(
      outletId: outletId,
      items: items,
      estimatedTotal: estimatedTotal,
      serviceCharge: serviceCharge,
      memberId: memberId,
      tableNumber: tableNumber,
      notes: notes,
    );
    if (replacement.id.isEmpty ||
        replacement.id.startsWith('OFF-') ||
        replacement.status.toLowerCase() != 'pending' ||
        replacement.paymentMethod.toUpperCase() != 'OPEN_BILL') {
      throw const OpenBillReplacementException(
        'Server tidak mengonfirmasi Open Bill pengganti sebagai transaksi pending.',
      );
    }

    try {
      final cancelled = await _checkoutRepository.cancelTransaction(
        transactionId: original.id,
        reason: 'Open Bill diperbarui dari halaman kasir',
      );
      if (cancelled.status.toLowerCase() != 'cancelled') {
        throw StateError(
          'Server tidak mengonfirmasi pembatalan Open Bill lama.',
        );
      }
      return OpenBillReplacementResult(
        status: OpenBillReplacementStatus.completed,
        replacement: replacement,
      );
    } catch (originalCancelError) {
      try {
        final compensated = await _checkoutRepository.cancelTransaction(
          transactionId: replacement.id,
          reason: 'Kompensasi penggantian Open Bill',
        );
        if (compensated.status.toLowerCase() != 'cancelled') {
          throw StateError(
            'Server tidak mengonfirmasi pembatalan Open Bill pengganti.',
          );
        }
        return OpenBillReplacementResult(
          status: OpenBillReplacementStatus
              .originalCancelFailedReplacementCancelled,
          replacement: replacement,
          originalCancelError: originalCancelError,
        );
      } catch (compensationError) {
        return OpenBillReplacementResult(
          status: OpenBillReplacementStatus.originalAndReplacementMayRemain,
          replacement: replacement,
          originalCancelError: originalCancelError,
          compensationError: compensationError,
        );
      }
    }
  }
}
