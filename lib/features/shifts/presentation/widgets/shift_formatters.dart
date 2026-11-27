import 'package:kawula_pos/framework/core/formatters/date_formatter.dart';

String formatShiftRupiah(num amount) {
  final digits = amount.round().abs().toString();
  final grouped = digits.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  return '${amount < 0 ? '- ' : ''}Rp $grouped';
}

String formatShiftTime(DateTime dateTime) {
  final local = dateTime.toLocal();
  return DateFormatter.formatTime(local);
}

String formatShiftDateTime(DateTime dateTime) {
  final local = dateTime.toLocal();
  return DateFormatter.formatDateTime(
    local,
    dateSeparator: '-',
    yearFirst: true,
    padYear: true,
  );
}
