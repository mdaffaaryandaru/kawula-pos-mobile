import 'package:kawula_pos/features/transactions/presentation/services/esc_pos_text_encoder.dart';
import 'package:kawula_pos/features/transactions/presentation/services/order_ticket_pdf.dart';

class EscPosOrderTicketBuilder {
  EscPosOrderTicketBuilder({EscPosTextEncoder? encoder})
    : _encoder = encoder ?? EscPosTextEncoder();

  final EscPosTextEncoder _encoder;

  Future<List<int>> build(OrderTicketData ticket) =>
      _encoder.encode(buildOrderTicketText(ticket), trailingNewlines: 3);
}
