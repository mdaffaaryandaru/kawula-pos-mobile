// Project imports:
import 'package:kawula_pos/features/inventories/domain/entities/inventory_item.dart';

sealed class InventoriesState {
  const InventoriesState();
}

final class InventoriesLoading extends InventoriesState {
  const InventoriesLoading();
}

final class InventoriesLoaded extends InventoriesState {
  const InventoriesLoaded(this.items, {this.errorMessage});

  final List<InventoryItem> items;
  final String? errorMessage;
}

final class InventoriesFailure extends InventoriesState {
  const InventoriesFailure(this.message);

  final String message;
}
