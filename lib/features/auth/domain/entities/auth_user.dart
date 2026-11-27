import 'package:kawula_pos/features/auth/domain/entities/user_role.dart';

class AuthUser {
  const AuthUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.hasPin,
    this.isOfflineSession = false,
  });

  final String id;
  final String name;
  final String email;
  final String role;
  final bool hasPin;
  final bool isOfflineSession;

  UserRole? get userRole => UserRole.fromApiValue(role);
}
