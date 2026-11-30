import 'dart:async';

import 'package:flutter/material.dart';
import 'package:kawula_pos/features/printer/domain/entities/printer_device.dart';
import 'package:kawula_pos/features/printer/domain/exceptions/printer_exception.dart';
import 'package:kawula_pos/features/printer/domain/services/printer_service.dart';
import 'package:kawula_pos/features/printer/presentation/services/esc_pos_test_receipt_builder.dart';

class PrinterSettingsPage extends StatefulWidget {
  const PrinterSettingsPage({
    super.key,
    required this.printerService,
    this.initialMessage,
  });

  final PrinterService printerService;
  final String? initialMessage;

  @override
  State<PrinterSettingsPage> createState() => _PrinterSettingsPageState();
}

class _PrinterSettingsPageState extends State<PrinterSettingsPage> {
  List<PrinterDevice> _pairedPrinters = const [];
  PrinterDevice? _selectedPrinter;
  bool? _bluetoothEnabled;
  bool _isConnected = false;
  bool _isRefreshing = false;
  bool _isConnecting = false;
  bool _isPrintingTest = false;
  bool _isDisconnecting = false;
  String? _message;
  bool _messageIsError = false;

  @override
  void initState() {
    super.initState();
    _message = widget.initialMessage;
    unawaited(_loadSelectedPrinter());
  }

  Future<void> _loadSelectedPrinter() async {
    try {
      final selectedPrinter = await widget.printerService.getSelectedPrinter();
      if (mounted) setState(() => _selectedPrinter = selectedPrinter);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _message = _friendlyMessage(error);
        _messageIsError = true;
      });
    }
  }

  Future<void> _refresh() async {
    setState(() {
      _isRefreshing = true;
      _message = null;
    });
    try {
      if (!await widget.printerService.requestPermissions()) {
        if (!mounted) return;
        setState(() {
          _bluetoothEnabled = null;
          _pairedPrinters = const [];
          _isConnected = false;
          _message = 'Izin Perangkat di Sekitar diperlukan untuk mengakses printer Bluetooth.';
          _messageIsError = true;
        });
        return;
      }

      final bluetoothEnabled = await widget.printerService.bluetoothEnabled;
      final pairedPrinters = await widget.printerService.getPairedPrinters();
      final selectedPrinter = await widget.printerService.getSelectedPrinter();
      final isConnected = await widget.printerService.connectionStatus;
      if (!mounted) return;
      setState(() {
        _bluetoothEnabled = bluetoothEnabled;
        _pairedPrinters = pairedPrinters;
        _selectedPrinter = selectedPrinter;
        _isConnected = isConnected;
        _message = bluetoothEnabled
            ? pairedPrinters.isEmpty
                  ? 'Belum ada printer dipasangkan. Pasangkan printer melalui pengaturan Bluetooth HP.'
                  : null
            : 'Bluetooth HP mati. Aktifkan Bluetooth lalu muat ulang daftar printer.';
        _messageIsError = !bluetoothEnabled;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _message = _friendlyMessage(error);
        _messageIsError = true;
      });
    } finally {
      if (mounted) setState(() => _isRefreshing = false);
    }
  }

  Future<void> _selectPrinter(PrinterDevice printer) async {
    setState(() {
      _message = null;
      _messageIsError = false;
    });
    try {
      await widget.printerService.selectPrinter(printer);
      if (!mounted) return;
      setState(() {
        _selectedPrinter = printer;
        _isConnected = false;
        _message = 'Printer ${printer.name} disimpan sebagai pilihan.';
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _message = _friendlyMessage(error);
        _messageIsError = true;
      });
    }
  }

  Future<void> _connect() async {
    setState(() {
      _isConnecting = true;
      _message = null;
    });
    try {
      await widget.printerService.connectSelectedPrinter();
      if (!mounted) return;
      setState(() {
        _isConnected = true;
        _message = 'Terhubung ke ${_selectedPrinter?.name ?? 'printer'}.';
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _message = _friendlyMessage(error);
        _messageIsError = true;
      });
    } finally {
      if (mounted) setState(() => _isConnecting = false);
    }
  }

  Future<void> _printTestReceipt() async {
    setState(() {
      _isPrintingTest = true;
      _message = null;
    });
    try {
      final bytes = await EscPosTestReceiptBuilder().build();
      await widget.printerService.printBytes(bytes);
      if (!mounted) return;
      setState(() {
        _isConnected = true;
        _message = 'Data test struk berhasil dikirim ke printer.';
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _message = _friendlyMessage(error);
        _messageIsError = true;
      });
    } finally {
      if (mounted) setState(() => _isPrintingTest = false);
    }
  }

  Future<void> _disconnect() async {
    setState(() {
      _isDisconnecting = true;
      _message = null;
    });
    try {
      await widget.printerService.disconnect();
      if (!mounted) return;
      setState(() {
        _isConnected = false;
        _message = 'Koneksi printer diputus.';
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _message = _friendlyMessage(error);
        _messageIsError = true;
      });
    } finally {
      if (mounted) setState(() => _isDisconnecting = false);
    }
  }

  Future<void> _clearSelectedPrinter() async {
    try {
      await widget.printerService.clearSelectedPrinter();
      if (!mounted) return;
      setState(() {
        _selectedPrinter = null;
        _isConnected = false;
        _message = 'Pilihan printer dihapus.';
        _messageIsError = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _message = _friendlyMessage(error);
        _messageIsError = true;
      });
    }
  }

  String _friendlyMessage(Object error) => error is PrinterException
      ? error.message
      : 'Pengaturan printer gagal diproses. Coba lagi.';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isBusy =
        _isRefreshing || _isConnecting || _isPrintingTest || _isDisconnecting;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Printer Bluetooth'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: isBusy ? null : _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Pasangkan printer terlebih dahulu melalui pengaturan Bluetooth HP. '
            'Kawula POS hanya menampilkan perangkat yang sudah dipasangkan.',
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: Icon(
                _bluetoothEnabled == null
                    ? Icons.bluetooth
                    : _bluetoothEnabled!
                    ? Icons.bluetooth_connected
                    : Icons.bluetooth_disabled,
              ),
              title: const Text('Status Bluetooth HP'),
              subtitle: Text(
                _bluetoothEnabled == null
                    ? 'Belum diperiksa'
                    : _bluetoothEnabled!
                    ? 'Aktif'
                    : 'Mati',
              ),
              trailing: _isRefreshing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : null,
            ),
          ),
          if (_selectedPrinter case final selected?) ...[
            Card(
              child: ListTile(
                leading: Icon(
                  _isConnected ? Icons.print : Icons.print_outlined,
                  color: _isConnected ? theme.colorScheme.primary : null,
                ),
                title: Text(selected.name),
                subtitle: Text(selected.macAddress),
                trailing: Text(_isConnected ? 'Terhubung' : 'Dipilih'),
              ),
            ),
          ] else ...[
            const Card(
              child: ListTile(
                leading: Icon(Icons.print_disabled_outlined),
                title: Text('Belum ada printer pilihan'),
              ),
            ),
          ],
          if (_message != null) ...[
            const SizedBox(height: 8),
            Text(
              _message!,
              style: TextStyle(
                color: _messageIsError
                    ? theme.colorScheme.error
                    : theme.colorScheme.primary,
              ),
            ),
          ],
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: isBusy ? null : _refresh,
            icon: const Icon(Icons.search),
            label: Text(
              _isRefreshing
                  ? 'Memeriksa Bluetooth...'
                  : 'Periksa Bluetooth & printer berpasangan',
            ),
          ),
          const SizedBox(height: 20),
          Text('PRINTER BERPASANGAN', style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          if (_pairedPrinters.isEmpty)
            const Text('Daftar kosong. Periksa Bluetooth dan pairing printer.')
          else
            ..._pairedPrinters.map(
              (printer) => Card(
                child: RadioListTile<PrinterDevice>(
                  value: printer,
                  groupValue: _selectedPrinter,
                  onChanged: isBusy
                      ? null
                      : (value) {
                          if (value != null) unawaited(_selectPrinter(value));
                        },
                  title: Text(printer.name),
                  subtitle: Text(printer.macAddress),
                ),
              ),
            ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: isBusy || _selectedPrinter == null ? null : _connect,
            icon: const Icon(Icons.link),
            label: Text(_isConnecting ? 'Menghubungkan...' : 'Hubungkan'),
          ),
          OutlinedButton.icon(
            onPressed: isBusy || _selectedPrinter == null
                ? null
                : _printTestReceipt,
            icon: const Icon(Icons.receipt_long_outlined),
            label: Text(
              _isPrintingTest ? 'Mengirim test struk...' : 'Cetak Test Struk',
            ),
          ),
          if (_isConnected)
            TextButton.icon(
              onPressed: isBusy ? null : _disconnect,
              icon: const Icon(Icons.link_off),
              label: Text(
                _isDisconnecting ? 'Memutuskan...' : 'Putuskan koneksi',
              ),
            ),
          if (_selectedPrinter != null)
            TextButton(
              onPressed: isBusy ? null : _clearSelectedPrinter,
              child: const Text('Hapus pilihan printer'),
            ),
        ],
      ),
    );
  }
}

Future<void> openPrinterSettings(
  BuildContext context, {
  required PrinterService printerService,
  String? initialMessage,
}) async {
  await Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => PrinterSettingsPage(
        printerService: printerService,
        initialMessage: initialMessage,
      ),
    ),
  );
}
