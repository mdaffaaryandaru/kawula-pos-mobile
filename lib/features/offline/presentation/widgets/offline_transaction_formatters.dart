import 'package:kawula_pos/framework/core/formatters/date_formatter.dart';

String formatOfflineTransactionDate(DateTime value) {
  final date = value.toLocal();
  return DateFormatter.formatDateTime(
    date,
    dateSeparator: '-',
    padYear: true,
  );
}
