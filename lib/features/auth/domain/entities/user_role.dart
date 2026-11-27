enum UserRole {
  admin('Admin'),
  cashier('Kasir'),
  manager('Manajer');

  const UserRole(this.apiValue);

  final String apiValue;

  static UserRole? fromApiValue(String value) => switch (value) {
    'Admin' => UserRole.admin,
    'Kasir' => UserRole.cashier,
    'Manajer' => UserRole.manager,
    _ => null,
  };
}
