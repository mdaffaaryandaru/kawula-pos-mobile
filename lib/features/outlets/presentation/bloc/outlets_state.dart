// Project imports:
import 'package:kawula_pos/features/outlets/domain/entities/outlet.dart';

sealed class OutletsState {
  const OutletsState();
}

final class OutletsLoading extends OutletsState {
  const OutletsLoading();
}

final class OutletsLoaded extends OutletsState {
  const OutletsLoaded({required this.outlets, this.errorMessage});

  final List<Outlet> outlets;
  final String? errorMessage;
}

final class OutletsFailure extends OutletsState {
  const OutletsFailure(this.message);

  final String message;
}
