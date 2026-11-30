import 'package:flutter/material.dart';
import 'package:kawula_pos/features/transactions/presentation/models/item_sales_report.dart';
import 'package:kawula_pos/features/transactions/presentation/pages/admin_transaction_report_page.dart';
import 'package:kawula_pos/framework/widgets/responsive_data_table.dart';
import 'package:kawula_pos/theme/app_colors.dart';

class ItemSalesTable extends StatelessWidget {
  const ItemSalesTable({super.key, required this.items});

  final List<ItemSalesReportRow> items;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < 760) {
        return Column(
          children: items
              .map((item) => _itemCard(item))
              .toList(growable: false),
        );
      }

      final header = Theme.of(context).textTheme.labelSmall?.copyWith(
        color: AppColors.textSecondary,
        fontWeight: FontWeight.w800,
        letterSpacing: .6,
      );
      return ResponsiveDataTable(
        minWidth: constraints.maxWidth,
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(17),
        ),
        headingRowColor: const WidgetStatePropertyAll(Color(0xFFF9FAFC)),
        horizontalMargin: 16,
        columnSpacing: 22,
        dataRowMinHeight: 56,
        dataRowMaxHeight: 72,
        columns: [
          DataColumn(label: Text('ITEM', style: header)),
          DataColumn(label: Text('QTY TERJUAL', style: header), numeric: true),
          DataColumn(label: Text('TRANSAKSI', style: header), numeric: true),
          DataColumn(label: Text('OMZET', style: header), numeric: true),
        ],
        rows: items
            .map(
              (item) => DataRow(
                cells: [
                  DataCell(
                    SizedBox(
                      width: 240,
                      child: Text(
                        item.productName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  DataCell(Text(formatItemQuantity(item.totalQty))),
                  DataCell(Text(formatItemQuantity(item.orderCount))),
                  DataCell(
                    Text(
                      formatRupiah(item.totalSales),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            )
            .toList(growable: false),
      );
    },
  );

  Widget _itemCard(ItemSalesReportRow item) => Container(
    margin: const EdgeInsets.only(bottom: 9),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border.all(color: AppColors.border),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.productName,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                'Qty ${formatItemQuantity(item.totalQty)} · '
                '${formatItemQuantity(item.orderCount)} transaksi',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
            ),
            Text(
              formatRupiah(item.totalSales),
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ],
    ),
  );
}
