// Project imports:
import 'package:kawula_pos/features/discounts/domain/entities/discount_definition.dart';
import 'package:kawula_pos/features/membership_programs/domain/entities/membership_program.dart';
import 'package:kawula_pos/features/products/domain/entities/catalog_product.dart';

sealed class MembershipProgramState {
  const MembershipProgramState();
}

final class MembershipProgramLoading extends MembershipProgramState {
  const MembershipProgramLoading();
}

final class MembershipProgramLoaded extends MembershipProgramState {
  const MembershipProgramLoaded({
    required this.program,
    required this.products,
    required this.discounts,
    this.errorMessage,
  });

  final MembershipProgram program;
  final List<CatalogProduct> products;
  final List<DiscountDefinition> discounts;
  final String? errorMessage;
}

final class MembershipProgramFailure extends MembershipProgramState {
  const MembershipProgramFailure(this.message);

  final String message;
}
