// Project imports:
import 'package:kawula_pos/features/shifts/domain/entities/active_shift.dart';

sealed class AdminShiftsState {
  const AdminShiftsState();
}

final class AdminShiftsLoading extends AdminShiftsState {
  const AdminShiftsLoading();
}

final class AdminShiftsLoaded extends AdminShiftsState {
  const AdminShiftsLoaded({
    required this.shifts,
    required this.statusFilter,
    this.errorMessage,
  });

  final List<ActiveShift> shifts;
  final String? statusFilter;
  final String? errorMessage;
}

final class AdminShiftsFailure extends AdminShiftsState {
  const AdminShiftsFailure(this.message);

  final String message;
}
