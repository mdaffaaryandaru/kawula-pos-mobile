// Project imports:
import 'package:kawula_pos/features/payment_method/domain/entities/payment_method.dart';

sealed class PaymentMethodsState {
  const PaymentMethodsState();
}

final class PaymentMethodsLoading extends PaymentMethodsState {
  const PaymentMethodsLoading();
}

final class PaymentMethodsLoaded extends PaymentMethodsState {
  const PaymentMethodsLoaded({required this.paymentMethods, this.errorMessage});

  final List<PaymentMethod> paymentMethods;
  final String? errorMessage;
}

final class PaymentMethodsFailure extends PaymentMethodsState {
  const PaymentMethodsFailure(this.message);

  final String message;
}
