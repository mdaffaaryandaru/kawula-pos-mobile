// Project imports:
import 'package:kawula_pos/features/members/domain/entities/member.dart';
import 'package:kawula_pos/features/products/domain/entities/cart_item.dart';
import 'package:kawula_pos/features/products/domain/entities/catalog_product.dart';

class CartState {
  const CartState(
    this.items, {
    this.receiptNotes = '',
    this.tableNumber = '',
    this.defaultOutletId,
    this.defaultOutletName = '',
    String? selectedOutletId,
    String? selectedOutletName,
    this.selectedMember,
    this.useServiceCharge = true,
  }) : selectedOutletId = selectedOutletId ?? defaultOutletId,
       selectedOutletName = selectedOutletName ?? defaultOutletName;

  final List<CartItem> items;
  final String receiptNotes;
  final String tableNumber;
  final String? defaultOutletId;
  final String defaultOutletName;
  final String? selectedOutletId;
  final String selectedOutletName;
  final Member? selectedMember;
  final bool useServiceCharge;

  CartState copyWith({
    List<CartItem>? items,
    String? receiptNotes,
    String? tableNumber,
    String? selectedOutletId,
    String? selectedOutletName,
    Member? selectedMember,
    bool clearSelectedMember = false,
    bool? useServiceCharge,
  }) => CartState(
    items ?? this.items,
    receiptNotes: receiptNotes ?? this.receiptNotes,
    tableNumber: tableNumber ?? this.tableNumber,
    defaultOutletId: defaultOutletId,
    defaultOutletName: defaultOutletName,
    selectedOutletId: selectedOutletId ?? this.selectedOutletId,
    selectedOutletName: selectedOutletName ?? this.selectedOutletName,
    selectedMember: clearSelectedMember
        ? null
        : selectedMember ?? this.selectedMember,
    useServiceCharge: useServiceCharge ?? this.useServiceCharge,
  );

  int quantityForProduct(String productId) => items
      .where((item) => item.product.id == productId)
      .fold(0, (total, item) => total + item.quantity);

  CartStockIssue? validateProductQuantity(
    CatalogProduct product, {
    required int quantity,
    String? excludingSelectionKey,
  }) {
    final currentQuantity = items
        .where(
          (item) =>
              item.product.id == product.id &&
              item.selectionKey != excludingSelectionKey,
        )
        .fold(0, (total, item) => total + item.quantity);

    switch (product.stockStatus) {
      case ProductStockStatus.available:
        if (currentQuantity + quantity > product.stock!) {
          return CartStockIssue(
            productName: product.name,
            message:
                'Stok ${product.name} tidak mencukupi. '
                'Tersedia ${product.stock} unit, '
                'di keranjang $currentQuantity unit.',
          );
        }
        break;
      case ProductStockStatus.outOfStock:
        return CartStockIssue(
          productName: product.name,
          message: 'Stok ${product.name} habis.',
        );
      case ProductStockStatus.unavailable:
        return CartStockIssue(
          productName: product.name,
          message: 'Stok ${product.name} tidak tersedia.',
        );
    }
    return null;
  }

  List<CartStockIssue> get stockIssues {
    final productItems = <String, CartItem>{};
    for (final item in items) {
      productItems.putIfAbsent(item.product.id, () => item);
    }
    return [
      for (final item in productItems.values)
        ?validateProductQuantity(item.product, quantity: 0),
    ];
  }

  int get totalQuantity =>
      items.fold(0, (total, item) => total + item.quantity);

  num get estimatedSubtotal =>
      items.fold(0, (total, item) => total + item.unitPrice * item.quantity);

  num get estimatedUndiscountedSubtotal => items.fold(
    0,
    (total, item) => total + item.undiscountedUnitPrice * item.quantity,
  );

  num get estimatedDiscount =>
      estimatedUndiscountedSubtotal - estimatedSubtotal;

  bool get isEmpty => items.isEmpty;
}

class CartStockIssue {
  const CartStockIssue({required this.productName, required this.message});

  final String productName;
  final String message;
}
