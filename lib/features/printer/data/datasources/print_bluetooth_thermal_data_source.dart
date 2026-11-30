import 'package:kawula_pos/features/printer/domain/entities/printer_device.dart';
import 'package:kawula_pos/features/printer/domain/services/bluetooth_printer_driver.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

class PrintBluetoothThermalDataSource implements BluetoothPrinterDriver {
  @override
  Future<bool> requestPermissions() =>
      PrintBluetoothThermal.isPermissionBluetoothGranted;

  @override
  Future<bool> get bluetoothEnabled => PrintBluetoothThermal.bluetoothEnabled;

  @override
  Future<List<PrinterDevice>> getPairedPrinters() async {
    final devices = await PrintBluetoothThermal.pairedBluetooths;
    return devices
        .map(
          (device) =>
              PrinterDevice(name: device.name, macAddress: device.macAdress),
        )
        .toList(growable: false);
  }

  @override
  Future<bool> get connectionStatus => PrintBluetoothThermal.connectionStatus;

  @override
  Future<bool> connect(String macAddress) =>
      PrintBluetoothThermal.connect(macPrinterAddress: macAddress);

  @override
  Future<bool> writeBytes(List<int> bytes) =>
      PrintBluetoothThermal.writeBytes(bytes);

  @override
  Future<bool> disconnect() => PrintBluetoothThermal.disconnect;
}
