// Project imports:
import 'package:kawula_pos/features/auth/domain/entities/auth_user.dart';

sealed class UserManagementState {
  const UserManagementState();
}

final class UserManagementLoading extends UserManagementState {
  const UserManagementLoading();
}

final class UserManagementLoaded extends UserManagementState {
  const UserManagementLoaded(this.users, {this.errorMessage});

  final List<AuthUser> users;
  final String? errorMessage;
}

final class UserManagementFailure extends UserManagementState {
  const UserManagementFailure(this.message);

  final String message;
}
