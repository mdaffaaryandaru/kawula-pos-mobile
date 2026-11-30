import 'package:kawula_pos/features/printer/domain/entities/printer_device.dart';
import 'package:kawula_pos/features/printer/domain/exceptions/printer_exception.dart';
import 'package:kawula_pos/features/printer/domain/repositories/printer_selection_repository.dart';
import 'package:kawula_pos/features/printer/domain/services/bluetooth_printer_driver.dart';
import 'package:kawula_pos/features/printer/domain/services/printer_service.dart';

class BluetoothPrinterService implements PrinterService {
  BluetoothPrinterService({
    required BluetoothPrinterDriver driver,
    required PrinterSelectionRepository selectionRepository,
  }) : _driver = driver,
       _selectionRepository = selectionRepository;

  final BluetoothPrinterDriver _driver;
  final PrinterSelectionRepository _selectionRepository;
  String? _connectedMacAddress;

  @override
  Future<bool> requestPermissions() => _driver.requestPermissions();

  @override
  Future<bool> get bluetoothEnabled => _driver.bluetoothEnabled;

  @override
  Future<List<PrinterDevice>> getPairedPrinters() async {
    if (!await requestPermissions()) {
      throw const PrinterPermissionDeniedException();
    }
    return _driver.getPairedPrinters();
  }

  @override
  Future<PrinterDevice?> getSelectedPrinter() =>
      _selectionRepository.getSelectedPrinter();

  @override
  Future<void> selectPrinter(PrinterDevice printer) async {
    final previous = await getSelectedPrinter();
    if (previous?.macAddress != printer.macAddress &&
        await _driver.connectionStatus) {
      await disconnect();
    }
    await _selectionRepository.saveSelectedPrinter(printer);
  }

  @override
  Future<void> clearSelectedPrinter() async {
    if (await _driver.connectionStatus) await disconnect();
    await _selectionRepository.clearSelectedPrinter();
  }

  @override
  Future<bool> get connectionStatus async {
    if (!await requestPermissions()) {
      throw const PrinterPermissionDeniedException();
    }
    return _driver.connectionStatus;
  }

  @override
  Future<void> connectSelectedPrinter() async {
    if (!await requestPermissions()) {
      throw const PrinterPermissionDeniedException();
    }
    if (!await bluetoothEnabled) {
      throw const PrinterBluetoothDisabledException();
    }

    final selectedPrinter = await getSelectedPrinter();
    if (selectedPrinter == null) {
      throw const PrinterNotSelectedException();
    }
    final pairedPrinters = await _driver.getPairedPrinters();
    if (!pairedPrinters.any(
      (printer) => printer.macAddress == selectedPrinter.macAddress,
    )) {
      throw const PrinterNotPairedException();
    }

    final isConnected = await _driver.connectionStatus;
    if (isConnected && _connectedMacAddress == selectedPrinter.macAddress) {
      return;
    }
    if (isConnected) await disconnect();

    if (!await _driver.connect(selectedPrinter.macAddress)) {
      _connectedMacAddress = null;
      throw const PrinterConnectionException();
    }
    _connectedMacAddress = selectedPrinter.macAddress;
  }

  @override
  Future<void> disconnect() async {
    try {
      if (!await _driver.disconnect()) {
        throw const PrinterDisconnectException();
      }
    } finally {
      _connectedMacAddress = null;
    }
  }

  @override
  Future<void> printBytes(List<int> bytes) async {
    if (bytes.isEmpty) throw const PrinterWriteException();
    await connectSelectedPrinter();

    try {
      if (!await _driver.writeBytes(bytes)) {
        throw const PrinterWriteException();
      }
    } on Object catch (error, stackTrace) {
      try {
        await disconnect();
      } on Object {
        throw const PrinterWriteException();
      }
      if (error is PrinterException) rethrow;
      Error.throwWithStackTrace(const PrinterWriteException(), stackTrace);
    }
  }
}
