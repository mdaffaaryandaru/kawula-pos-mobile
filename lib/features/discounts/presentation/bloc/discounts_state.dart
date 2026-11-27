// Project imports:
import 'package:kawula_pos/features/discounts/domain/entities/discount_definition.dart';

sealed class DiscountsState {
  const DiscountsState();
}

final class DiscountsLoading extends DiscountsState {
  const DiscountsLoading();
}

final class DiscountsLoaded extends DiscountsState {
  const DiscountsLoaded({required this.discounts, this.errorMessage});

  final List<DiscountDefinition> discounts;
  final String? errorMessage;
}

final class DiscountsFailure extends DiscountsState {
  const DiscountsFailure(this.message);

  final String message;
}
