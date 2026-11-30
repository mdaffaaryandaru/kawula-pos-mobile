import 'package:kawula_pos/features/transactions/presentation/models/transaction_receipt_data.dart';
import 'package:kawula_pos/features/transactions/presentation/services/esc_pos_text_encoder.dart';
import 'package:kawula_pos/features/transactions/presentation/services/receipt_text_builder.dart';

class EscPosReceiptBuilder {
  EscPosReceiptBuilder({EscPosTextEncoder? encoder})
    : _encoder = encoder ?? EscPosTextEncoder();

  final EscPosTextEncoder _encoder;

  Future<List<int>> build(TransactionReceiptData receipt) =>
      _encoder.encode(buildReceiptText(receipt), trailingNewlines: 4);
}
