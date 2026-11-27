// Project imports:
import 'package:kawula_pos/features/product_units/domain/entities/product_unit.dart';

sealed class ProductUnitsState {
  const ProductUnitsState();
}

final class ProductUnitsLoading extends ProductUnitsState {
  const ProductUnitsLoading();
}

final class ProductUnitsLoaded extends ProductUnitsState {
  const ProductUnitsLoaded(this.units, {this.errorMessage});

  final List<ProductUnit> units;
  final String? errorMessage;
}

final class ProductUnitsFailure extends ProductUnitsState {
  const ProductUnitsFailure(this.message);

  final String message;
}
