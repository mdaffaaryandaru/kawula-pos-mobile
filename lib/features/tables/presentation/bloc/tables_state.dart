// Project imports:
import 'package:kawula_pos/features/table_areas/domain/entities/table_area.dart';
import 'package:kawula_pos/features/tables/domain/entities/managed_table.dart';

sealed class TablesState {
  const TablesState();
}

final class TablesLoading extends TablesState {
  const TablesLoading();
}

final class TablesLoaded extends TablesState {
  const TablesLoaded({
    required this.tables,
    required this.areas,
    this.errorMessage,
  });

  final List<ManagedTable> tables;
  final List<TableArea> areas;
  final String? errorMessage;
}

final class TablesFailure extends TablesState {
  const TablesFailure(this.message);

  final String message;
}
