import 'dart:convert';

import 'package:kawula_pos/features/printer/domain/exceptions/printer_exception.dart';
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';

class EscPosTextEncoder {
  static const codeTable = 'CP1252';
  static const columns = 32;

  Future<List<int>> encode(String text, {required int trailingNewlines}) async {
    if (trailingNewlines < 1) throw ArgumentError.value(trailingNewlines);

    final normalizedText = text.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final lines = normalizedText.split('\n');
    while (lines.isNotEmpty && lines.last.isEmpty) {
      lines.removeLast();
    }
    if (lines.isEmpty ||
        lines.any(
          (line) => line.runes.length > columns || line.contains('\n'),
        )) {
      throw const InvalidPrinterTextException();
    }

    for (final rune in normalizedText.runes) {
      if (rune > 255 ||
          rune == 0x00a0 ||
          rune == 0x00b4 ||
          rune == 0x00bb ||
          rune == 0x2019 ||
          rune == 0x2022) {
        throw UnsupportedPrinterCharacterException(
          rune.toRadixString(16).toUpperCase().padLeft(4, '0'),
        );
      }
    }

    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm58, profile, codec: latin1);
    final bytes = <int>[
      ...generator.reset(),
      ...generator.setGlobalCodeTable(codeTable),
    ];
    final content = '${lines.join('\n')}${'\n' * (trailingNewlines - 1)}';
    bytes.addAll(
      generator.text(
        content,
        styles: const PosStyles(fontType: PosFontType.fontA),
        maxCharsPerLine: columns,
      ),
    );
    return bytes;
  }
}
