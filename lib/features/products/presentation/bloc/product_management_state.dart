// Project imports:
import 'package:kawula_pos/features/categories/domain/entities/managed_category.dart';
import 'package:kawula_pos/features/inventories/domain/entities/inventory_item.dart';
import 'package:kawula_pos/features/product_units/domain/entities/product_unit.dart';
import 'package:kawula_pos/features/products/domain/entities/product_management.dart';

sealed class ProductManagementState {
  const ProductManagementState();
}

final class ProductManagementLoading extends ProductManagementState {
  const ProductManagementLoading();
}

final class ProductManagementLoaded extends ProductManagementState {
  const ProductManagementLoaded({
    required this.products,
    required this.categories,
    required this.variantGroups,
    required this.inventories,
    required this.productUnits,
    this.errorMessage,
  });

  final List<ManagedProduct> products;
  final List<ManagedCategory> categories;
  final List<ManagedVariantGroup> variantGroups;
  final List<InventoryItem> inventories;
  final List<ProductUnit> productUnits;
  final String? errorMessage;
}

final class ProductManagementFailure extends ProductManagementState {
  const ProductManagementFailure(this.message);

  final String message;
}
