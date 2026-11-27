import 'package:kawula_pos/features/auth/domain/entities/user_role.dart';

bool canUseOfflineSales(UserRole? role) =>
    role == UserRole.admin || role == UserRole.cashier;
