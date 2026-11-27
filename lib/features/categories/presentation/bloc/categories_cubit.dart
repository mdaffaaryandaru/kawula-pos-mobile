// Package imports:
import 'package:flutter_bloc/flutter_bloc.dart';

// Project imports:
import 'package:kawula_pos/features/categories/domain/repositories/categories_repository.dart';
import 'package:kawula_pos/features/categories/presentation/bloc/categories_state.dart';
import 'package:kawula_pos/framework/core/network/network_error_handler.dart';

class CategoriesCubit extends Cubit<CategoriesState> {
  CategoriesCubit(this._repository) : super(const CategoriesLoading());

  final CategoriesRepository _repository;

  Future<void> load() async {
    emit(const CategoriesLoading());
    try {
      emit(CategoriesLoaded(categories: await _repository.getCategories()));
    } catch (error) {
      emit(CategoriesFailure(_messageFor(error)));
    }
  }

  Future<bool> saveCategory({
    String? categoryId,
    required String name,
    required String description,
    required bool isActive,
  }) async {
    try {
      await _repository.saveCategory(
        categoryId: categoryId,
        name: name,
        description: description,
        isActive: isActive,
      );
      await load();
      return state is CategoriesLoaded;
    } catch (error) {
      _emitOperationError(error);
      return false;
    }
  }

  Future<bool> deleteCategory(String categoryId) async {
    try {
      await _repository.deleteCategory(categoryId);
      await load();
      return state is CategoriesLoaded;
    } catch (error) {
      _emitOperationError(error);
      return false;
    }
  }

  void _emitOperationError(Object error) {
    final currentState = state;
    if (currentState is CategoriesLoaded) {
      emit(
        CategoriesLoaded(
          categories: currentState.categories,
          errorMessage: _messageFor(error),
        ),
      );
    } else {
      emit(CategoriesFailure(_messageFor(error)));
    }
  }

  String _messageFor(Object error) {
    return userFacingErrorMessage(error);
  }
}
