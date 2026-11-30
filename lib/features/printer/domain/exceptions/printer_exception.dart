sealed class PrinterException implements Exception {
  const PrinterException(this.message);

  final String message;

  @override
  String toString() => message;
}

final class PrinterPermissionDeniedException extends PrinterException {
  const PrinterPermissionDeniedException()
    : super(
        'Izin Perangkat di Sekitar ditolak. Izinkan Bluetooth di pengaturan aplikasi.',
      );
}

final class PrinterBluetoothDisabledException extends PrinterException {
  const PrinterBluetoothDisabledException()
    : super('Bluetooth HP mati. Aktifkan Bluetooth lalu coba lagi.');
}

final class PrinterNotSelectedException extends PrinterException {
  const PrinterNotSelectedException()
    : super('Printer belum dipilih. Pilih printer Bluetooth terlebih dahulu.');
}

final class PrinterNotPairedException extends PrinterException {
  const PrinterNotPairedException()
    : super(
        'Printer pilihan tidak ditemukan di perangkat yang sudah dipasangkan. '
        'Pasangkan printer melalui pengaturan Bluetooth HP.',
      );
}

final class PrinterConnectionException extends PrinterException {
  const PrinterConnectionException()
    : super(
        'Tidak dapat terhubung ke printer. Pastikan printer menyala, sudah '
        'dipasangkan, dan mendukung Bluetooth Classic (SPP).',
      );
}

final class PrinterWriteException extends PrinterException {
  const PrinterWriteException()
    : super(
        'Data cetak gagal dikirim. Periksa koneksi printer lalu coba lagi.',
      );
}

final class PrinterDisconnectException extends PrinterException {
  const PrinterDisconnectException()
    : super('Koneksi printer tidak dapat diputus dengan aman.');
}

final class PrinterSettingsStorageException extends PrinterException {
  const PrinterSettingsStorageException()
    : super(
        'Pengaturan printer tersimpan tidak dapat dibaca. Pilih ulang printer.',
      );
}

final class UnsupportedPrinterCharacterException extends PrinterException {
  const UnsupportedPrinterCharacterException(this.characterCode)
    : super(
        'Teks memuat karakter U+$characterCode yang tidak didukung oleh '
        'code page printer. Ganti karakter tersebut dengan karakter standar.',
      );

  final String characterCode;
}

final class InvalidPrinterTextException extends PrinterException {
  const InvalidPrinterTextException()
    : super('Data struk tidak sesuai lebar printer thermal 58 mm.');
}
