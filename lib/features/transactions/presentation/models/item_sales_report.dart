import 'package:kawula_pos/features/transactions/domain/entities/checkout.dart';

class ItemSalesReportRow {
  const ItemSalesReportRow({
    required this.key,
    required this.productId,
    required this.productName,
    required this.totalQty,
    required this.totalSales,
    required this.orderCount,
  });

  final String key;
  final String productId;
  final String productName;
  final int totalQty;
  final num totalSales;
  final int orderCount;
}

class ItemSalesReportSummary {
  const ItemSalesReportSummary({
    required this.totalQty,
    required this.totalSales,
    required this.itemTypeCount,
  });

  final int totalQty;
  final num totalSales;
  final int itemTypeCount;
}

List<ItemSalesReportRow> aggregateItemSales(
  Iterable<TransactionRecord> transactions, {
  String query = '',
}) {
  final normalizedQuery = _normalizeItemName(query);
  final rows = <String, _ItemSalesAccumulator>{};

  for (final transaction in transactions) {
    if (transaction.status.toLowerCase() != 'completed') continue;
    final countedProductKeys = <String>{};

    for (final item in transaction.items) {
      final normalizedName = _normalizeItemName(item.productName);
      final productId = item.productId.trim();
      final key = productId.isEmpty ? 'name:$normalizedName' : 'id:$productId';
      final row = rows.putIfAbsent(
        key,
        () => _ItemSalesAccumulator(
          key: key,
          productId: productId,
          productName: item.productName.trim().isEmpty
              ? 'Produk'
              : item.productName.trim(),
        ),
      );
      row
        ..totalQty += item.quantity
        ..totalSales += item.price * item.quantity;
      if (countedProductKeys.add(key)) row.orderCount++;
    }
  }

  final result =
      rows.values
          .map(
            (row) => ItemSalesReportRow(
              key: row.key,
              productId: row.productId,
              productName: row.productName,
              totalQty: row.totalQty,
              totalSales: row.totalSales,
              orderCount: row.orderCount,
            ),
          )
          .toList()
        ..sort((a, b) => b.totalSales.compareTo(a.totalSales));
  return normalizedQuery.isEmpty
      ? result
      : result
            .where(
              (row) =>
                  _normalizeItemName(row.productName).contains(normalizedQuery),
            )
            .toList(growable: false);
}

ItemSalesReportSummary summarizeItemSales(Iterable<ItemSalesReportRow> rows) {
  var totalQty = 0;
  num totalSales = 0;
  var itemTypeCount = 0;
  for (final row in rows) {
    totalQty += row.totalQty;
    totalSales += row.totalSales;
    itemTypeCount++;
  }
  return ItemSalesReportSummary(
    totalQty: totalQty,
    totalSales: totalSales,
    itemTypeCount: itemTypeCount,
  );
}

String formatItemQuantity(int quantity) => quantity.toString().replaceAllMapped(
  RegExp(r'\B(?=(\d{3})+(?!\d))'),
  (_) => '.',
);

String _normalizeItemName(String value) =>
    value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

class _ItemSalesAccumulator {
  _ItemSalesAccumulator({
    required this.key,
    required this.productId,
    required this.productName,
  });

  final String key;
  final String productId;
  final String productName;
  int totalQty = 0;
  num totalSales = 0;
  int orderCount = 0;
}
