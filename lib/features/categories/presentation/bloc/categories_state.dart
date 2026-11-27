// Project imports:
import 'package:kawula_pos/features/categories/domain/entities/managed_category.dart';

sealed class CategoriesState {
  const CategoriesState();
}

final class CategoriesLoading extends CategoriesState {
  const CategoriesLoading();
}

final class CategoriesLoaded extends CategoriesState {
  const CategoriesLoaded({required this.categories, this.errorMessage});

  final List<ManagedCategory> categories;
  final String? errorMessage;
}

final class CategoriesFailure extends CategoriesState {
  const CategoriesFailure(this.message);

  final String message;
}
