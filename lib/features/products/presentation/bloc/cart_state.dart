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
    this.selectedMemberId,
    this.selectedMemberName = '',
    this.selectedMemberPhoneNumber = '',
    this.useServiceCharge = true,
    this.editingOpenBillId,
    this.openBillBaselineQuantities = const {},
    this.openBillBaselineQuantitiesByProductId = const {},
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
  final String? selectedMemberId;
  final String selectedMemberName;
  final String selectedMemberPhoneNumber;
  final bool useServiceCharge;
  final String? editingOpenBillId;
  final Map<String, int> openBillBaselineQuantities;
  final Map<String, int> openBillBaselineQuantitiesByProductId;

  CartState copyWith({
    List<CartItem>? items,
    String? receiptNotes,
    String? tableNumber,
    String? selectedOutletId,
    String? selectedOutletName,
    Member? selectedMember,
    String? selectedMemberId,
    String? selectedMemberName,
    String? selectedMemberPhoneNumber,
    bool clearSelectedMember = false,
    bool? useServiceCharge,
    String? editingOpenBillId,
    bool clearEditingOpenBill = false,
    Map<String, int>? openBillBaselineQuantities,
    Map<String, int>? openBillBaselineQuantitiesByProductId,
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
    selectedMemberId: clearSelectedMember
        ? null
        : selectedMemberId ?? this.selectedMemberId,
    selectedMemberName: clearSelectedMember
        ? ''
        : selectedMemberName ?? this.selectedMemberName,
    selectedMemberPhoneNumber: clearSelectedMember
        ? ''
        : selectedMemberPhoneNumber ?? this.selectedMemberPhoneNumber,
    useServiceCharge: useServiceCharge ?? this.useServiceCharge,
    editingOpenBillId: clearEditingOpenBill
        ? null
        : editingOpenBillId ?? this.editingOpenBillId,
    openBillBaselineQuantities:
        openBillBaselineQuantities ?? this.openBillBaselineQuantities,
    openBillBaselineQuantitiesByProductId:
        openBillBaselineQuantitiesByProductId ??
        this.openBillBaselineQuantitiesByProductId,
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

    if (product.stockStatus == ProductStockStatus.unavailable) {
      return CartStockIssue(
        productName: product.name,
        message: 'Stok ${product.name} tidak tersedia.',
      );
    }

    final baselineReservedQuantity = editingOpenBillId == null
        ? 0
        : openBillBaselineQuantitiesByProductId[product.id] ?? 0;
    final availableQuantity = product.stock! + baselineReservedQuantity;
    if (currentQuantity + quantity > availableQuantity) {
      if (product.stockStatus == ProductStockStatus.outOfStock &&
          baselineReservedQuantity == 0) {
        return CartStockIssue(
          productName: product.name,
          message: 'Stok ${product.name} habis.',
        );
      }
      return CartStockIssue(
        productName: product.name,
        message:
            'Stok ${product.name} tidak mencukupi. '
            'Batas termasuk Open Bill ini $availableQuantity unit, '
            'di keranjang $currentQuantity unit.',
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
