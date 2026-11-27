// Project imports:
import 'package:kawula_pos/features/balances/domain/entities/balance.dart';

sealed class BalancesState {
  const BalancesState();
}

final class BalancesLoading extends BalancesState {
  const BalancesLoading();
}

final class BalancesLoaded extends BalancesState {
  const BalancesLoaded({
    required this.balances,
    required this.history,
    this.errorMessage,
  });

  final List<BalanceAccount> balances;
  final List<BalanceHistoryEntry> history;
  final String? errorMessage;
}

final class BalancesFailure extends BalancesState {
  const BalancesFailure(this.message);

  final String message;
}
