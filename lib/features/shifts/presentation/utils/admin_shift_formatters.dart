import 'package:kawula_pos/framework/core/formatters/date_formatter.dart';

String adminShiftInitials(String value) {
  final parts = value
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .take(2)
      .toList(growable: false);
  if (parts.isEmpty) return 'K';
  return parts.map((part) => part[0].toUpperCase()).join();
}

String formatAdminShiftRupiah(num amount) {
  final digits = amount.abs().toInt().toString();
  final result = StringBuffer(amount < 0 ? '-Rp ' : 'Rp ');
  for (var index = 0; index < digits.length; index++) {
    if (index > 0 && (digits.length - index) % 3 == 0) result.write('.');
    result.write(digits[index]);
  }
  return result.toString();
}

String formatAdminShiftDateTime(DateTime? value) {
  if (value == null) return 'Waktu tidak tersedia';
  final local = value.toLocal();
  return DateFormatter.formatDateTime(local);
}
