import 'package:kawula_pos/features/products/domain/entities/cart_item.dart';
import 'package:kawula_pos/features/transactions/domain/entities/checkout.dart';

abstract interface class ServerOpenBillCreator {
  Future<CheckoutResult> createServerOpenBillReplacement({
    required String outletId,
    required List<CartItem> items,
    required num estimatedTotal,
    required num serviceCharge,
    String? memberId,
    String? tableNumber,
    String? notes,
  });
}
