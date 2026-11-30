// Flutter imports:
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
// Project imports:
import 'package:kawula_pos/features/balances/domain/entities/balance.dart';
import 'package:kawula_pos/features/balances/domain/repositories/balances_repository.dart';
import 'package:kawula_pos/features/printer/domain/exceptions/printer_exception.dart';
import 'package:kawula_pos/features/printer/domain/services/printer_service.dart';
import 'package:kawula_pos/features/printer/presentation/pages/printer_settings_page.dart';
import 'package:kawula_pos/features/outlets/domain/entities/outlet.dart';
import 'package:kawula_pos/features/outlets/domain/repositories/outlets_repository.dart';
import 'package:kawula_pos/features/transactions/domain/entities/checkout.dart';
import 'package:kawula_pos/features/transactions/domain/repositories/checkout_repository.dart';
import 'package:kawula_pos/features/transactions/presentation/dialogs/transaction_details_dialog.dart';
import 'package:kawula_pos/features/transactions/presentation/models/transaction_receipt_data.dart';
import 'package:kawula_pos/features/transactions/presentation/services/esc_pos_receipt_builder.dart';
import 'package:kawula_pos/features/transactions/presentation/services/transaction_receipt_pdf.dart';
import 'package:kawula_pos/features/transactions/presentation/services/transaction_report_csv.dart';
import 'package:kawula_pos/features/transactions/presentation/widgets/admin_report_expense_dialog.dart';
import 'package:kawula_pos/features/transactions/presentation/widgets/admin_report_summary_widgets.dart';
import 'package:kawula_pos/features/transactions/presentation/widgets/admin_transaction_report_builder.dart';
import 'package:kawula_pos/framework/core/formatters/date_formatter.dart';
import 'package:kawula_pos/framework/core/network/network_error_handler.dart';
// Package imports:
import 'package:printing/printing.dart';

class ReportData {
  const ReportData({required this.transactions, required this.history});

  final List<TransactionRecord> transactions;
  final List<BalanceHistoryEntry> history;
}

class AdminTransactionReportPage extends StatefulWidget {
  const AdminTransactionReportPage({
    super.key,
    required this.checkoutRepository,
    required this.balancesRepository,
    this.outletsRepository,
    this.canRecordExpenses = true,
  });

  final CheckoutRepository checkoutRepository;
  final BalancesRepository balancesRepository;
  final OutletsRepository? outletsRepository;
  final bool canRecordExpenses;

  @override
  State<AdminTransactionReportPage> createState() =>
      AdminTransactionReportPageState();
}

class AdminTransactionReportPageState
    extends State<AdminTransactionReportPage> {
  late DateTime startDate;
  late DateTime endDate;
  late Future<ReportData> _report;
  final TextEditingController transactionQueryController =
      TextEditingController();
  final TextEditingController itemQueryController = TextEditingController();
  String query = '';
  String itemQuery = '';
  String statusFilter = 'all';
  String paymentFilter = 'all';
  bool showItemReport = false;
  List<Outlet> outlets = const [];
  bool outletsLoading = true;
  String? outletsError;
  String outletFilter = 'all';

  void updateState(VoidCallback update) {
    if (!mounted) return;
    setState(update);
  }

  @override
  void dispose() {
    transactionQueryController.dispose();
    itemQueryController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    final today = _dateOnly(DateTime.now());
    startDate = today;
    endDate = today;
    _report = _loadReport();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadOutletOptions();
    });
  }

  Future<ReportData> _loadReport() async {
    final transactionsFuture = widget.checkoutRepository.getTransactions();
    if (!widget.canRecordExpenses) {
      return ReportData(
        transactions: await transactionsFuture,
        history: const [],
      );
    }
    final results = await Future.wait<Object>([
      transactionsFuture,
      widget.balancesRepository.getHistory(),
    ]);
    return ReportData(
      transactions: results[0] as List<TransactionRecord>,
      history: results[1] as List<BalanceHistoryEntry>,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Laporan Transaksi')),
      body: FutureBuilder<ReportData>(
        future: _report,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            final outletMessage = outletsLoading
                ? 'Daftar Outlet masih dimuat; filter Outlet belum tersedia.'
                : outletsError != null
                ? 'Filter Outlet tidak tersedia: $outletsError'
                : outlets.isEmpty
                ? 'Data Outlet kosong; filter Outlet tidak tersedia.'
                : null;
            return ReportMessage(
              message: [
                userFacingErrorMessage(snapshot.error!),
                ?outletMessage,
              ].join('\n\n'),
              action: TextButton(
                onPressed: refreshReport,
                child: const Text('Coba lagi'),
              ),
            );
          }
          final data = snapshot.data;
          if (data == null) {
            return const ReportMessage(message: 'Data laporan tidak tersedia.');
          }
          return buildReport(context, data);
        },
      ),
    );
  }

  void refreshReport() {
    setState(() {
      _report = _loadReport();
    });
    refreshOutletOptions();
  }

  void refreshOutletOptions() {
    setState(() {
      outletsLoading = true;
      outletsError = null;
    });
    _loadOutletOptions();
  }

  Future<void> _loadOutletOptions() async {
    final repository = widget.outletsRepository;
    if (repository == null) {
      if (!mounted) return;
      setState(() {
        outletsLoading = false;
        outletsError = 'Repository daftar Outlet tidak tersedia.';
      });
      return;
    }

    try {
      final loadedOutlets = await repository.getOutlets();
      if (!mounted) return;
      setState(() {
        outlets = loadedOutlets;
        outletsLoading = false;
        outletsError = null;
        if (outletFilter != 'all' &&
            !loadedOutlets.any((outlet) => outlet.id == outletFilter)) {
          outletFilter = 'all';
        }
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        outletsLoading = false;
        outletsError = userFacingErrorMessage(error);
      });
    }
  }

  Future<void> recordExpense(List<BalanceHistoryEntry> history) async {
    final methods = history
        .map((entry) => entry.paymentMethod)
        .where((method) => method.isNotEmpty)
        .toSet();
    methods.add('CASH');
    final success = await showDialog<bool>(
      context: context,
      builder: (context) => RecordExpenseDialog(
        paymentMethods: methods.toList()..sort(),
        repository: widget.balancesRepository,
      ),
    );
    if (!mounted || success != true) return;
    refreshReport();
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Biaya berhasil dicatat.')));
  }

  Future<void> chooseDateRange() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: startDate, end: endDate),
    );
    if (!mounted || range == null) return;
    setState(() {
      startDate = _dateOnly(range.start);
      endDate = _dateOnly(range.end);
    });
  }

  Future<void> exportCsv(List<TransactionRecord> transactions) async {
    try {
      await TransactionReportCsv.share(
        transactions: transactions,
        startDate: startDate,
        endDate: endDate,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(userFacingErrorMessage(error))));
    }
  }

  Future<void> showTransactionDetails(TransactionRecord transaction) async {
    try {
      final detail = await widget.checkoutRepository.getTransaction(
        transaction.id,
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (_) => TransactionDetailsDialog(
          transaction: detail.withFallbackDetails(transaction),
          repository: widget.checkoutRepository,
          onCompleted: refreshReport,
          onPrint: _printTransactionReceipt,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(userFacingErrorMessage(error))));
    }
  }

  Future<void> _printTransactionReceipt(TransactionRecord transaction) async {
    final printerService = defaultTargetPlatform == TargetPlatform.android
        ? context.read<PrinterService>()
        : null;
    try {
      final settings = await widget.checkoutRepository.getSettings();
      final receipt = TransactionReceiptData.fromTransaction(
        transaction,
        logoUrl: settings.logoUrl,
      );
      if (printerService != null) {
        await printerService.printBytes(
          await EscPosReceiptBuilder().build(receipt),
        );
      } else {
        final logoBytes = await loadTransactionReceiptLogo(receipt);
        await Printing.layoutPdf(
          name: 'struk-${transaction.id}.pdf',
          onLayout: (_) =>
              buildTransactionReceiptPdf(receipt, logoBytes: logoBytes).save(),
        );
      }
    } on PrinterNotSelectedException catch (error) {
      if (!mounted || printerService == null) return;
      await openPrinterSettings(
        context,
        printerService: printerService,
        initialMessage: error.message,
      );
    } catch (error) {
      if (!mounted) return;
      final message = error is PrinterException
          ? error.message
          : userFacingErrorMessage(error);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  bool inSelectedRange(TransactionRecord transaction) =>
      dateInSelectedRange(transaction.createdAt);

  bool dateInSelectedRange(DateTime? date) {
    if (date == null) return false;
    final day = _dateOnly(date.toLocal());
    return !day.isBefore(startDate) && !day.isAfter(endDate);
  }
}

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

String _formatDate(DateTime date) => DateFormatter.formatDate(date);

String _formatDateTime(DateTime? date) {
  if (date == null) return 'Tanggal tidak tersedia';
  return DateFormatter.formatDateTime(date.toLocal(), dateTimeSeparator: ', ');
}

String _statusLabel(String status) => switch (status.toLowerCase()) {
  'completed' => 'Selesai',
  'pending' => 'Open bill',
  'cancelled' => 'Dibatalkan',
  'refunded' => 'Refund',
  _ => status,
};

String _formatRupiah(num amount) {
  final digits = amount.abs().toInt().toString();
  final result = StringBuffer(amount < 0 ? '- Rp ' : 'Rp ');
  for (var index = 0; index < digits.length; index++) {
    if (index > 0 && (digits.length - index) % 3 == 0) result.write('.');
    result.write(digits[index]);
  }
  if (amount % 1 != 0) {
    result
      ..write(',')
      ..write((amount.abs() % 1).toStringAsFixed(2).substring(2));
  }
  return result.toString();
}

String formatDate(DateTime date) => _formatDate(date);

String formatDateTime(DateTime? date) => _formatDateTime(date);

String statusLabel(String status) => _statusLabel(status);

String formatRupiah(num amount) => _formatRupiah(amount);
