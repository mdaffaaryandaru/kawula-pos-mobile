// Package imports:
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kawula_pos/features/members/domain/entities/member.dart';
// Project imports:
import 'package:kawula_pos/features/products/domain/entities/cart_item.dart';
import 'package:kawula_pos/features/products/domain/entities/catalog_product.dart';
import 'package:kawula_pos/features/products/presentation/bloc/cart_state.dart';

class CartCubit extends Cubit<CartState> {
  CartCubit({String? defaultOutletId, String defaultOutletName = ''})
    : super(
        CartState(
          [],
          defaultOutletId: defaultOutletId,
          defaultOutletName: defaultOutletName,
        ),
      );

  String? addProduct(
    CatalogProduct product, {
    List<SelectedProductVariant> selectedVariants = const [],
  }) {
    final key = CartItem(
      product: product,
      quantity: 1,
      selectedVariants: selectedVariants,
    ).selectionKey;
    final items = [...state.items];
    final index = items.indexWhere((item) => item.selectionKey == key);
    final currentQuantity = index == -1 ? 0 : items[index].quantity;
    final issue = state.validateProductQuantity(
      product,
      quantity: currentQuantity + 1,
      excludingSelectionKey: index == -1 ? null : key,
    );
    if (issue != null) return issue.message;

    if (index == -1) {
      items.add(
        CartItem(
          product: product,
          quantity: 1,
          selectedVariants: List.unmodifiable(selectedVariants),
        ),
      );
    } else {
      final item = items[index];
      items[index] = CartItem(
        product: item.product,
        quantity: item.quantity + 1,
        selectedVariants: item.selectedVariants,
        notes: item.notes,
      );
    }
    emit(state.copyWith(items: List.unmodifiable(items)));
    return null;
  }

  String? updateVariants(
    String selectionKey,
    List<SelectedProductVariant> selectedVariants,
  ) {
    final items = [...state.items];
    final index = items.indexWhere((item) => item.selectionKey == selectionKey);
    if (index == -1) return null;

    final item = items[index];
    final updatedItem = CartItem(
      product: item.product,
      quantity: item.quantity,
      selectedVariants: List.unmodifiable(selectedVariants),
      notes: item.notes,
    );
    if (items.asMap().entries.any(
      (entry) =>
          entry.key != index &&
          entry.value.selectionKey == updatedItem.selectionKey,
    )) {
      return 'Produk dengan kombinasi varian tersebut sudah ada di keranjang.';
    }
    if (state.editingOpenBillId == null) {
      final issue = state.validateProductQuantity(
        item.product,
        quantity: item.quantity,
        excludingSelectionKey: selectionKey,
      );
      if (issue != null) return issue.message;
    }

    items[index] = updatedItem;
    emit(state.copyWith(items: List.unmodifiable(items)));
    return null;
  }

  String? increment(String selectionKey) {
    return _updateQuantity(selectionKey, 1);
  }

  void decrement(String selectionKey) {
    _updateQuantity(selectionKey, -1);
  }

  void remove(String selectionKey) {
    emit(
      state.copyWith(
        items: List.unmodifiable(
          state.items.where((item) => item.selectionKey != selectionKey),
        ),
      ),
    );
  }

  void updateNotes(String selectionKey, String notes) {
    final items = [...state.items];
    final index = items.indexWhere((item) => item.selectionKey == selectionKey);
    if (index == -1) return;
    final item = items[index];
    items[index] = CartItem(
      product: item.product,
      quantity: item.quantity,
      selectedVariants: item.selectedVariants,
      notes: notes,
    );
    emit(state.copyWith(items: List.unmodifiable(items)));
  }

  void updateReceiptNotes(String notes) {
    if (notes == state.receiptNotes) return;
    emit(state.copyWith(receiptNotes: notes));
  }

  void updateTableNumber(String tableNumber) {
    if (tableNumber == state.tableNumber) return;
    emit(state.copyWith(tableNumber: tableNumber));
  }

  void selectOutlet(String outletId, {String outletName = ''}) {
    if (outletId == state.selectedOutletId &&
        outletName == state.selectedOutletName) {
      return;
    }
    emit(
      state.copyWith(
        selectedOutletId: outletId,
        selectedOutletName: outletName,
      ),
    );
  }

  void resetOutletToShift() {
    final defaultOutletId = state.defaultOutletId;
    if (defaultOutletId != null) {
      selectOutlet(defaultOutletId, outletName: state.defaultOutletName);
    }
  }

  void selectMember(Member? member) {
    if (member == state.selectedMember &&
        member?.id == state.selectedMemberId) {
      return;
    }
    emit(
      state.copyWith(
        selectedMember: member,
        selectedMemberId: member?.id,
        selectedMemberName: member?.name ?? '',
        selectedMemberPhoneNumber: member?.phoneNumber ?? '',
        clearSelectedMember: member == null,
      ),
    );
  }

  void loadOpenBill({
    required String transactionId,
    required List<CartItem> items,
    required String outletId,
    required String outletName,
    required String tableNumber,
    required String receiptNotes,
    required String? memberId,
    required String memberName,
    required String memberPhoneNumber,
    required bool useServiceCharge,
  }) {
    final baselineQuantitiesByProductId = <String, int>{};
    for (final item in items) {
      baselineQuantitiesByProductId.update(
        item.product.id,
        (quantity) => quantity + item.quantity,
        ifAbsent: () => item.quantity,
      );
    }

    emit(
      CartState(
        List.unmodifiable(items),
        receiptNotes: receiptNotes,
        tableNumber: tableNumber,
        defaultOutletId: state.defaultOutletId,
        defaultOutletName: state.defaultOutletName,
        selectedOutletId: outletId,
        selectedOutletName: outletName,
        selectedMemberId: memberId,
        selectedMemberName: memberName,
        selectedMemberPhoneNumber: memberPhoneNumber,
        useServiceCharge: useServiceCharge,
        editingOpenBillId: transactionId,
        openBillBaselineQuantities: Map.unmodifiable({
          for (final item in items) item.selectionKey: item.quantity,
        }),
        openBillBaselineQuantitiesByProductId: Map.unmodifiable(
          baselineQuantitiesByProductId,
        ),
      ),
    );
  }

  void setServiceChargeEnabled(bool enabled) {
    if (enabled == state.useServiceCharge) return;
    emit(state.copyWith(useServiceCharge: enabled));
  }

  void clear() => emit(
    CartState(
      [],
      defaultOutletId: state.defaultOutletId,
      defaultOutletName: state.defaultOutletName,
      selectedOutletId: state.defaultOutletId,
      selectedOutletName: state.defaultOutletName,
    ),
  );

  void updateStockFromProducts(Iterable<CatalogProduct> products) {
    final refreshedProducts = {
      for (final product in products) product.id: product,
    };
    var changed = false;
    final items = state.items
        .map((item) {
          final refreshedProduct = refreshedProducts[item.product.id];
          if (refreshedProduct == null ||
              item.product.stock == refreshedProduct.stock) {
            return item;
          }

          changed = true;
          final product = item.product;
          return CartItem(
            product: CatalogProduct(
              id: product.id,
              name: product.name,
              price: product.price,
              imageUrl: product.imageUrl,
              isActive: product.isActive,
              category: product.category,
              variantGroups: product.variantGroups,
              images: product.images,
              stock: refreshedProduct.stock,
              discount: product.discount,
              discountId: product.discountId,
            ),
            quantity: item.quantity,
            selectedVariants: item.selectedVariants,
            notes: item.notes,
          );
        })
        .toList(growable: false);

    if (changed) {
      emit(state.copyWith(items: List.unmodifiable(items)));
    }
  }

  String? _updateQuantity(String selectionKey, int change) {
    final items = [...state.items];
    final index = items.indexWhere((item) => item.selectionKey == selectionKey);
    if (index == -1) return null;

    final item = items[index];
    final quantity = item.quantity + change;
    if (change > 0) {
      final issue = state.validateProductQuantity(
        item.product,
        quantity: quantity,
        excludingSelectionKey: selectionKey,
      );
      if (issue != null) return issue.message;
    }
    if (quantity <= 0) {
      items.removeAt(index);
    } else {
      items[index] = CartItem(
        product: item.product,
        quantity: quantity,
        selectedVariants: item.selectedVariants,
        notes: item.notes,
      );
    }
    emit(state.copyWith(items: List.unmodifiable(items)));
    return null;
  }
}
