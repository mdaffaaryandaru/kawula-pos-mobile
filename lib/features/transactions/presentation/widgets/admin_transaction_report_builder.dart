// Flutter imports:
import 'package:flutter/material.dart';

// Project imports:
import 'package:kawula_pos/features/transactions/domain/entities/checkout.dart';
import 'package:kawula_pos/features/transactions/presentation/models/item_sales_report.dart';
import 'package:kawula_pos/features/transactions/presentation/pages/admin_transaction_report_page.dart';
import 'package:kawula_pos/features/transactions/presentation/widgets/admin_report_filter_widgets.dart';
import 'package:kawula_pos/features/transactions/presentation/widgets/admin_report_item_widgets.dart';
import 'package:kawula_pos/features/transactions/presentation/widgets/admin_report_profit_widgets.dart';
import 'package:kawula_pos/features/transactions/presentation/widgets/admin_report_summary_widgets.dart';
import 'package:kawula_pos/features/transactions/presentation/widgets/admin_report_transaction_widgets.dart';
import 'package:kawula_pos/framework/widgets/master_data_header.dart';
import 'package:kawula_pos/theme/app_colors.dart';

extension AdminTransactionReportBuilder on AdminTransactionReportPageState {
  Widget buildReport(BuildContext context, ReportData data) {
    final dateFilteredTransactions =
        data.transactions
            .where(inSelectedRange)
            .where(
              (transaction) =>
                  outletFilter == 'all' || transaction.outletId == outletFilter,
            )
            .toList()
          ..sort((a, b) {
            final aDate = a.createdAt;
            final bDate = b.createdAt;
            if (aDate == null) return 1;
            if (bDate == null) return -1;
            return bDate.compareTo(aDate);
          });
    final expenses = data.history.where((entry) {
      return entry.type.toLowerCase() == 'expense' &&
          dateInSelectedRange(entry.createdAt);
    }).toList();
    final normalizedQuery = query.trim().toLowerCase();
    final filteredTransactions = dateFilteredTransactions.where((transaction) {
      final matchesQuery =
          normalizedQuery.isEmpty ||
          transaction.id.toLowerCase().contains(normalizedQuery) ||
          transaction.paymentMethod.toLowerCase().contains(normalizedQuery) ||
          transaction.status.toLowerCase().contains(normalizedQuery) ||
          transaction.notes.toLowerCase().contains(normalizedQuery) ||
          transaction.items.any(
            (item) => item.productName.toLowerCase().contains(normalizedQuery),
          );
      final matchesStatus =
          statusFilter == 'all' ||
          transaction.status.toLowerCase() == statusFilter;
      final matchesPayment =
          paymentFilter == 'all' ||
          transaction.paymentMethod.toLowerCase() == paymentFilter;
      return matchesQuery && matchesStatus && matchesPayment;
    }).toList();

    final completed = filteredTransactions
        .where((transaction) => transaction.status.toLowerCase() == 'completed')
        .toList();
    final pending = filteredTransactions
        .where((transaction) => transaction.status.toLowerCase() == 'pending')
        .toList();
    final cancelled = filteredTransactions
        .where((transaction) => transaction.status.toLowerCase() == 'cancelled')
        .length;
    final refunded = filteredTransactions
        .where((transaction) => transaction.status.toLowerCase() == 'refunded')
        .length;
    final sales = completed.fold<num>(
      0,
      (total, transaction) => total + transaction.totalAmount,
    );
    final openBills = pending.fold<num>(
      0,
      (total, transaction) => total + transaction.totalAmount,
    );
    final cogs = completed.fold<num>(
      0,
      (total, transaction) => total + transaction.cogs,
    );
    final expenseTotal = expenses.fold<num>(
      0,
      (total, entry) => total + entry.amount.abs(),
    );
    final serviceCharge = completed.fold<num>(
      0,
      (total, transaction) => total + transaction.serviceCharge,
    );
    final tax = completed.fold<num>(
      0,
      (total, transaction) => total + transaction.taxAmount,
    );
    final netProfit = sales - cogs - serviceCharge - tax - expenseTotal;
    final paymentMethods =
        dateFilteredTransactions
            .map((transaction) => transaction.paymentMethod)
            .where((method) => method.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    final itemRows = aggregateItemSales(
      dateFilteredTransactions,
      query: itemQuery,
    );
    final itemSummary = summarizeItemSales(itemRows);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        MasterDataHeader(
          eyebrow: 'LAPORAN',
          title: showItemReport
              ? 'Analisis Penjualan Per Item'
              : 'Transaksi Masuk',
          description: showItemReport
              ? 'Ringkasan item terjual dan omzet pada rentang tanggal yang dipilih.'
              : 'Default menampilkan transaksi hari ini, termasuk penjualan, open bill, dan pembatalan.',
          onRefresh: refreshReport,
          addLabel: 'Catat Biaya',
          onAdd: widget.canRecordExpenses && !showItemReport
              ? () => recordExpense(data.history)
              : null,
        ),
        const SizedBox(height: 14),
        Align(
          alignment: Alignment.centerLeft,
          child: SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: false,
                icon: Icon(Icons.receipt_long_outlined),
                label: Text('Transaksi'),
              ),
              ButtonSegment(
                value: true,
                icon: Icon(Icons.inventory_2_outlined),
                label: Text('Per Item'),
              ),
            ],
            selected: {showItemReport},
            onSelectionChanged: (selection) {
              if (selection.isEmpty) return;
              updateState(() => showItemReport = selection.first);
            },
          ),
        ),
        const SizedBox(height: 12),
        if (showItemReport)
          _buildItemSummary(itemSummary)
        else ...[
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 900
                  ? 4
                  : constraints.maxWidth >= 560
                  ? 2
                  : 1;
              return GridView.count(
                crossAxisCount: columns,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: columns == 1
                    ? 3.2
                    : columns == 2
                    ? 2.1
                    : 2.7,
                children: [
                  ReportMetric(
                    label: 'Omzet penjualan',
                    value: formatRupiah(sales),
                    detail:
                        'Cash: ${formatRupiah(_salesByMethod(completed, 'cash'))} · '
                        'Non-cash: ${formatRupiah(_salesByMethod(completed, 'cash', exclude: true))}',
                    color: const Color(0xFF2563EB),
                    background: const Color(0xFFF0F7FF),
                  ),
                  if (widget.canRecordExpenses)
                    ReportMetric(
                      label: 'Laba bersih',
                      value: formatRupiah(netProfit),
                      detail: 'Omzet - HPP - Pajak - Layanan - Biaya',
                      color: const Color(0xFF059669),
                      background: const Color(0xFFECFDF5),
                    ),
                  if (widget.canRecordExpenses)
                    ReportMetric(
                      label: 'Beban & operasional',
                      value: formatRupiah(cogs + expenseTotal),
                      detail:
                          'HPP: ${formatRupiah(cogs)} · Biaya: ${formatRupiah(expenseTotal)}',
                      color: const Color(0xFFDC2626),
                      background: const Color(0xFFFFF1F2),
                    ),
                  ReportMetric(
                    label: 'Open bill / transaksi',
                    value: formatRupiah(openBills),
                    detail: '${filteredTransactions.length} transaksi',
                    color: const Color(0xFFD97706),
                    background: const Color(0xFFFFFBEB),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 8),
          Text(
            '${completed.length} transaksi selesai · ${pending.length} open bill · '
            '$cancelled dibatalkan · $refunded refund',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
          ),
        ],
        const SizedBox(height: 16),
        ReportFilters(
          startDate: startDate,
          endDate: endDate,
          query: showItemReport ? itemQuery : query,
          queryController: showItemReport
              ? itemQueryController
              : transactionQueryController,
          status: statusFilter,
          payment: paymentFilter,
          paymentMethods: paymentMethods,
          outlets: outlets,
          outletsLoading: outletsLoading,
          outletsError: outletsError,
          selectedOutletId: outletFilter,
          onOutletChanged: (value) =>
              updateState(() => outletFilter = value ?? 'all'),
          onRetryOutlets: refreshOutletOptions,
          resultCount: showItemReport
              ? itemRows.length
              : filteredTransactions.length,
          itemsView: showItemReport,
          onChooseRange: chooseDateRange,
          onQueryChanged: (value) => updateState(() {
            if (showItemReport) {
              itemQuery = value;
            } else {
              query = value;
            }
          }),
          onStatusChanged: (value) =>
              updateState(() => statusFilter = value ?? 'all'),
          onPaymentChanged: (value) =>
              updateState(() => paymentFilter = value ?? 'all'),
          onExport: showItemReport || filteredTransactions.isEmpty
              ? null
              : () => exportCsv(filteredTransactions),
        ),
        const SizedBox(height: 12),
        if (showItemReport && itemRows.isEmpty)
          const ReportMessage(
            message: 'Tidak ada item selesai sesuai periode atau pencarian.',
          )
        else if (showItemReport)
          ItemSalesTable(items: itemRows)
        else if (filteredTransactions.isEmpty)
          const ReportMessage(
            message: 'Tidak ada transaksi sesuai filter yang dipilih.',
          )
        else
          TransactionsTable(
            transactions: filteredTransactions,
            onTap: showTransactionDetails,
          ),
        if (!showItemReport && widget.canRecordExpenses) ...[
          const SizedBox(height: 16),
          if (outletFilter != 'all') ...[
            const Text(
              'Data biaya operasional tidak memiliki ID Outlet. Rincian biaya '
              'dan laba bersih tetap mencakup semua Outlet pada rentang tanggal.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
            ),
            const SizedBox(height: 8),
          ],
          ProfitSummary(
            sales: sales,
            cogs: cogs,
            serviceCharge: serviceCharge,
            tax: tax,
            expenses: expenseTotal,
            netProfit: netProfit,
            expenseEntries: expenses,
          ),
        ],
        if (!showItemReport && (cancelled > 0 || refunded > 0)) ...[
          const SizedBox(height: 10),
          Text(
            '${completed.length} selesai · ${pending.length} open bill · '
            '$cancelled dibatalkan · $refunded refund',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildItemSummary(ItemSalesReportSummary summary) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = constraints.maxWidth >= 560 ? 3 : 1;
      return GridView.count(
        crossAxisCount: columns,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: columns == 1 ? 3.2 : 2.5,
        children: [
          ReportMetric(
            label: 'Item Terjual',
            value: formatItemQuantity(summary.totalQty),
            detail: 'Jumlah seluruh kuantitas',
            color: const Color(0xFF2563EB),
            background: const Color(0xFFF0F7FF),
          ),
          ReportMetric(
            label: 'Omzet Item',
            value: formatRupiah(summary.totalSales),
            detail: 'Total harga item × kuantitas',
            color: const Color(0xFF059669),
            background: const Color(0xFFECFDF5),
          ),
          ReportMetric(
            label: 'Jenis Item',
            value: formatItemQuantity(summary.itemTypeCount),
            detail: 'Produk unik pada hasil',
            color: const Color(0xFFD97706),
            background: const Color(0xFFFFFBEB),
          ),
        ],
      );
    },
  );

  num _salesByMethod(
    List<TransactionRecord> completed,
    String method, {
    bool exclude = false,
  }) => completed
      .where(
        (transaction) =>
            (transaction.paymentMethod.toLowerCase() == method) != exclude,
      )
      .fold<num>(0, (total, transaction) => total + transaction.totalAmount);
}
