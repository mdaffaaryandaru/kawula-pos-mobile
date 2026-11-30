import 'package:kawula_pos/features/printer/domain/entities/printer_device.dart';

abstract interface class PrinterService {
  Future<bool> requestPermissions();

  Future<bool> get bluetoothEnabled;

  Future<List<PrinterDevice>> getPairedPrinters();

  Future<PrinterDevice?> getSelectedPrinter();

  Future<void> selectPrinter(PrinterDevice printer);

  Future<void> clearSelectedPrinter();

  Future<bool> get connectionStatus;

  Future<void> connectSelectedPrinter();

  Future<void> disconnect();

  Future<void> printBytes(List<int> bytes);
}
