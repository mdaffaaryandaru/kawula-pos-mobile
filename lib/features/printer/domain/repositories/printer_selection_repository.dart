import 'package:kawula_pos/features/printer/domain/entities/printer_device.dart';

abstract interface class PrinterSelectionRepository {
  Future<PrinterDevice?> getSelectedPrinter();

  Future<void> saveSelectedPrinter(PrinterDevice printer);

  Future<void> clearSelectedPrinter();
}
