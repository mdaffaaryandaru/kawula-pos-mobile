import 'package:kawula_pos/features/transactions/presentation/services/esc_pos_text_encoder.dart';

class EscPosTestReceiptBuilder {
  EscPosTestReceiptBuilder({EscPosTextEncoder? encoder})
    : _encoder = encoder ?? EscPosTextEncoder();

  final EscPosTextEncoder _encoder;

  Future<List<int>> build() => _encoder.encode(
    'KAWULA POS\n'
    'UJI PRINTER RPP02\n'
    'Kertas 58 mm - Font A\n'
    'Lebar 32 kolom\n'
    '${'-' * EscPosTextEncoder.columns}\n'
    'CP1252: Cafe - angka 123\n'
    'Jika teks terbaca, koneksi siap.',
    trailingNewlines: 3,
  );
}
