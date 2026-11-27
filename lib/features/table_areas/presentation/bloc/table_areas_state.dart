// Project imports:
import 'package:kawula_pos/features/outlets/domain/entities/outlet.dart';
import 'package:kawula_pos/features/table_areas/domain/entities/table_area.dart';

sealed class TableAreasState {
  const TableAreasState();
}

final class TableAreasLoading extends TableAreasState {
  const TableAreasLoading();
}

final class TableAreasLoaded extends TableAreasState {
  const TableAreasLoaded({
    required this.areas,
    required this.outlets,
    this.errorMessage,
  });

  final List<TableArea> areas;
  final List<Outlet> outlets;
  final String? errorMessage;
}

final class TableAreasFailure extends TableAreasState {
  const TableAreasFailure(this.message);

  final String message;
}
