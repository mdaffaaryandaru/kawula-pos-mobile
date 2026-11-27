// Package imports:
import 'package:flutter_bloc/flutter_bloc.dart';

// Project imports:
import 'package:kawula_pos/features/table_areas/domain/repositories/table_areas_repository.dart';
import 'package:kawula_pos/features/tables/domain/repositories/tables_repository.dart';
import 'package:kawula_pos/features/tables/presentation/bloc/tables_state.dart';
import 'package:kawula_pos/framework/core/network/network_error_handler.dart';

class TablesCubit extends Cubit<TablesState> {
  TablesCubit(this._repository, this._areasRepository)
    : super(const TablesLoading());

  final TablesRepository _repository;
  final TableAreasRepository _areasRepository;

  Future<void> load() async {
    emit(const TablesLoading());
    try {
      final tables = await _repository.getTables();
      final areas = await _areasRepository.getTableAreas();
      emit(TablesLoaded(tables: tables, areas: areas));
    } catch (error) {
      emit(TablesFailure(_messageFor(error)));
    }
  }

  Future<bool> saveTable({
    String? tableId,
    required String name,
    required String areaId,
    required int capacity,
    required String status,
    required bool isActive,
  }) async {
    try {
      await _repository.saveTable(
        tableId: tableId,
        name: name,
        areaId: areaId,
        capacity: capacity,
        status: status,
        isActive: isActive,
      );
      await load();
      return state is TablesLoaded;
    } catch (error) {
      _emitOperationError(error);
      return false;
    }
  }

  Future<bool> deleteTable(String tableId) async {
    try {
      await _repository.deleteTable(tableId);
      await load();
      return state is TablesLoaded;
    } catch (error) {
      _emitOperationError(error);
      return false;
    }
  }

  void _emitOperationError(Object error) {
    final currentState = state;
    if (currentState is TablesLoaded) {
      emit(
        TablesLoaded(
          tables: currentState.tables,
          areas: currentState.areas,
          errorMessage: _messageFor(error),
        ),
      );
    } else {
      emit(TablesFailure(_messageFor(error)));
    }
  }

  String _messageFor(Object error) {
    return userFacingErrorMessage(error);
  }
}
