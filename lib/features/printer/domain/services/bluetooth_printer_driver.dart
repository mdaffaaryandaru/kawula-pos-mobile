import 'package:kawula_pos/features/printer/domain/entities/printer_device.dart';

abstract interface class BluetoothPrinterDriver {
  Future<bool> requestPermissions();

  Future<bool> get bluetoothEnabled;

  Future<List<PrinterDevice>> getPairedPrinters();

  Future<bool> get connectionStatus;

  Future<bool> connect(String macAddress);

  Future<bool> writeBytes(List<int> bytes);

  Future<bool> disconnect();
}
