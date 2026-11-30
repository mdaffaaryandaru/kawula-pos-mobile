// Flutter imports:
import 'package:flutter/material.dart';

// Project imports:
import 'package:kawula_pos/features/outlets/domain/entities/outlet.dart';
import 'package:kawula_pos/features/transactions/presentation/pages/admin_transaction_report_page.dart';
import 'package:kawula_pos/theme/app_colors.dart';

class ReportFilters extends StatelessWidget {
  const ReportFilters({
    super.key,
    required this.startDate,
    required this.endDate,
    required this.query,
    required this.queryController,
    required this.status,
    required this.payment,
    required this.paymentMethods,
    required this.resultCount,
    required this.onChooseRange,
    required this.onQueryChanged,
    required this.onStatusChanged,
    required this.onPaymentChanged,
    required this.onExport,
    required this.outlets,
    required this.outletsLoading,
    required this.outletsError,
    required this.selectedOutletId,
    required this.onOutletChanged,
    required this.onRetryOutlets,
    this.itemsView = false,
  });

  final DateTime startDate;
  final DateTime endDate;
  final String query;
  final TextEditingController queryController;
  final String status;
  final String payment;
  final List<String> paymentMethods;
  final int resultCount;
  final VoidCallback onChooseRange;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<String?> onStatusChanged;
  final ValueChanged<String?> onPaymentChanged;
  final VoidCallback? onExport;
  final List<Outlet> outlets;
  final bool outletsLoading;
  final String? outletsError;
  final String selectedOutletId;
  final ValueChanged<String?> onOutletChanged;
  final VoidCallback onRetryOutlets;
  final bool itemsView;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border.all(color: AppColors.border),
      borderRadius: BorderRadius.circular(18),
    ),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final search = TextField(
          controller: queryController,
          onChanged: onQueryChanged,
          decoration: InputDecoration(
            hintText: itemsView
                ? 'Cari nama item...'
                : 'Cari ID, nama produk, atau pembayaran...',
            prefixIcon: const Icon(Icons.search_rounded, size: 19),
            suffixIcon: query.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Hapus pencarian',
                    onPressed: () {
                      queryController.clear();
                      onQueryChanged('');
                    },
                    icon: const Icon(Icons.close_rounded, size: 18),
                  ),
            filled: true,
            fillColor: AppColors.dashboardBackground,
            isDense: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: BorderSide.none,
            ),
          ),
        );
        final date = OutlinedButton.icon(
          onPressed: onChooseRange,
          icon: const Icon(Icons.calendar_today_outlined, size: 16),
          label: Text(
            '${formatDate(startDate)} – ${formatDate(endDate)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        );
        final statusField = itemsView
            ? null
            : _filterDropdown(
                value: status,
                label: 'Semua Status',
                options: const [
                  ('all', 'Semua Status'),
                  ('completed', 'Selesai'),
                  ('pending', 'Open bill'),
                  ('cancelled', 'Dibatalkan'),
                  ('refunded', 'Refund'),
                ],
                onChanged: onStatusChanged,
              );
        final paymentField = itemsView
            ? null
            : _filterDropdown(
                value: payment,
                label: 'Semua Pembayaran',
                options: [
                  const ('all', 'Semua Pembayaran'),
                  if (payment != 'all' &&
                      !paymentMethods.any(
                        (method) => method.toLowerCase() == payment,
                      ))
                    (payment, payment),
                  ...paymentMethods.map(
                    (method) => (method.toLowerCase(), method),
                  ),
                ],
                onChanged: onPaymentChanged,
              );
        final export = OutlinedButton.icon(
          onPressed: onExport,
          icon: const Icon(Icons.download_outlined, size: 17),
          label: const Text('CSV'),
        );
        final outletFilter = _outletFilter();

        if (constraints.maxWidth >= 1200) {
          return Row(
            children: [
              Expanded(flex: 3, child: search),
              const SizedBox(width: 8),
              SizedBox(width: 180, child: date),
              const SizedBox(width: 8),
              Expanded(flex: 2, child: outletFilter),
              const SizedBox(width: 8),
              if (!itemsView) ...[
                Expanded(child: statusField!),
                const SizedBox(width: 8),
                Expanded(child: paymentField!),
                const SizedBox(width: 8),
                export,
              ],
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            search,
            const SizedBox(height: 9),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                SizedBox(width: 190, child: date),
                SizedBox(width: 220, child: outletFilter),
                if (!itemsView) ...[
                  SizedBox(width: 170, child: statusField!),
                  SizedBox(width: 190, child: paymentField!),
                  export,
                ],
              ],
            ),
            const SizedBox(height: 8),
            Text(
              itemsView
                  ? '$resultCount item ditemukan'
                  : '$resultCount transaksi ditemukan',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11,
              ),
            ),
          ],
        );
      },
    ),
  );

  Widget _filterDropdown({
    required String value,
    required String label,
    required List<(String, String)> options,
    required ValueChanged<String?> onChanged,
  }) => DropdownButtonFormField<String>(
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(
      filled: true,
      fillColor: AppColors.dashboardBackground,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide.none,
      ),
    ),
    items: options
        .map(
          (option) => DropdownMenuItem(
            value: option.$1,
            child: Text(option.$2, overflow: TextOverflow.ellipsis),
          ),
        )
        .toList(growable: false),
    onChanged: onChanged,
  );

  Widget _outletFilter() {
    if (outletsLoading) {
      return _outletStatus(
        icon: Icons.sync,
        message: 'Memuat daftar Outlet...',
        trailing: const SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    if (outletsError != null) {
      return _outletStatus(
        icon: Icons.error_outline,
        message: 'Outlet gagal dimuat: $outletsError',
        trailing: TextButton(
          onPressed: onRetryOutlets,
          child: const Text('Coba lagi'),
        ),
      );
    }
    if (outlets.isEmpty) {
      return _outletStatus(
        icon: Icons.storefront_outlined,
        message: 'Data Outlet kosong; filter tidak tersedia.',
      );
    }

    final selectedValue =
        selectedOutletId == 'all' ||
            outlets.any((outlet) => outlet.id == selectedOutletId)
        ? selectedOutletId
        : 'all';
    return DropdownButtonFormField<String>(
      initialValue: selectedValue,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: 'Outlet',
        filled: true,
        fillColor: AppColors.dashboardBackground,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide.none,
        ),
      ),
      items: [
        const DropdownMenuItem(value: 'all', child: Text('Semua Outlet')),
        ...outlets.map(
          (outlet) => DropdownMenuItem(
            value: outlet.id,
            child: Text(
              outlet.isActive ? outlet.name : '${outlet.name} (Nonaktif)',
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
      onChanged: onOutletChanged,
    );
  }

  Widget _outletStatus({
    required IconData icon,
    required String message,
    Widget? trailing,
  }) => Container(
    constraints: const BoxConstraints(minHeight: 48),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: AppColors.dashboardBackground,
      borderRadius: BorderRadius.circular(13),
    ),
    child: Row(
      children: [
        Icon(icon, size: 17, color: AppColors.textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            message,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 4), trailing],
      ],
    ),
  );
}
