import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:kawula_pos/features/printer/domain/entities/printer_device.dart';
import 'package:kawula_pos/features/printer/domain/exceptions/printer_exception.dart';
import 'package:kawula_pos/features/printer/domain/repositories/printer_selection_repository.dart';

class SecurePrinterSelectionRepository implements PrinterSelectionRepository {
  SecurePrinterSelectionRepository(this._storage);

  static const _printerSelectionKey = 'kawula_bluetooth_printer_v1';

  final FlutterSecureStorage _storage;

  @override
  Future<PrinterDevice?> getSelectedPrinter() async {
    final savedValue = await _storage.read(key: _printerSelectionKey);
    if (savedValue == null) return null;

    try {
      final decoded = jsonDecode(savedValue);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Expected an object.');
      }
      final name = decoded['name'];
      final macAddress = decoded['macAddress'];
      if (name is! String ||
          name.trim().isEmpty ||
          macAddress is! String ||
          macAddress.trim().isEmpty) {
        throw const FormatException('Invalid printer fields.');
      }
      return PrinterDevice(name: name, macAddress: macAddress);
    } on FormatException {
      throw const PrinterSettingsStorageException();
    }
  }

  @override
  Future<void> saveSelectedPrinter(PrinterDevice printer) => _storage.write(
    key: _printerSelectionKey,
    value: jsonEncode({'name': printer.name, 'macAddress': printer.macAddress}),
  );

  @override
  Future<void> clearSelectedPrinter() =>
      _storage.delete(key: _printerSelectionKey);
}
