// Flutter imports:
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// Project imports:
import 'package:kawula_pos/features/products/presentation/pages/product_formatters.dart';
import 'package:kawula_pos/features/transactions/domain/entities/checkout.dart';
import 'package:kawula_pos/framework/core/formatters/date_formatter.dart';
import 'package:kawula_pos/theme/app_colors.dart';

Future<OpenBillSelection?> showOpenBillsDialog(
  BuildContext context,
  List<TransactionRecord> transactions, {
  required bool canUseServerActions,
}) {
  return showDialog<OpenBillSelection>(
    context: context,
    builder: (_) => _OpenBillsDialog(
      transactions: transactions,
      canUseServerActions: canUseServerActions,
    ),
  );
}

enum OpenBillAction { edit, pay, cancel }

class OpenBillSelection {
  const OpenBillSelection({required this.transaction, required this.action});

  final TransactionRecord transaction;
  final OpenBillAction action;
}

Future<bool> showCancelOpenBillConfirmation(
  BuildContext context,
  TransactionRecord transaction,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Batalkan Open Bill?'),
        content: Text(
          'Open Bill ${transaction.id} akan diubah statusnya menjadi dibatalkan. '
          'Tindakan ini tidak dapat dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Kembali'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            child: const Text('Batalkan Open Bill'),
          ),
        ],
      ),
    ) ??
    false;

Future<OpenBillPaymentInput?> showOpenBillPaymentDialog(
  BuildContext context, {
  required TransactionRecord transaction,
  required List<CheckoutPaymentMethod> methods,
}) {
  return showDialog<OpenBillPaymentInput>(
    context: context,
    builder: (_) =>
        _OpenBillPaymentDialog(transaction: transaction, methods: methods),
  );
}

class OpenBillPaymentInput {
  const OpenBillPaymentInput({
    required this.paymentMethod,
    required this.paidAmount,
    required this.pin,
  });

  final String paymentMethod;
  final num paidAmount;
  final String pin;
}

class _OpenBillsDialog extends StatelessWidget {
  const _OpenBillsDialog({
    required this.transactions,
    required this.canUseServerActions,
  });

  final List<TransactionRecord> transactions;
  final bool canUseServerActions;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return Dialog(
      insetPadding: const EdgeInsets.all(20),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 640,
          maxHeight: size.height * .78,
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Daftar Open Bill',
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: transactions.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final transaction = transactions[index];
                  final itemCount = transaction.items.fold<int>(
                    0,
                    (total, item) => total + item.quantity,
                  );
                  final isOffline = transaction.id.startsWith('OFF-');
                  final actionsEnabled = !isOffline && canUseServerActions;
                  return Material(
                    color: isOffline
                        ? const Color(0xFFFFF7ED)
                        : const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: isOffline
                              ? const Color(0xFFFB923C)
                              : const Color(0xFFFBBF24),
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.receipt_long_outlined),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      transaction.cashierName.isEmpty
                                          ? 'Kasir'
                                          : transaction.cashierName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      'Meja: ${transaction.tableNumber.isEmpty ? '—' : transaction.tableNumber} · '
                                      'Outlet: ${transaction.outletName.isEmpty ? 'Tidak tersedia' : transaction.outletName}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: AppColors.textSecondary,
                                          ),
                                    ),
                                    Text(
                                      _formatDate(transaction.createdAt),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: AppColors.textSecondary,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    formatRupiah(transaction.totalAmount),
                                    style: const TextStyle(
                                      color: Color(0xFFB45309),
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    '$itemCount item',
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(
                                          color: AppColors.textSecondary,
                                        ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          if (isOffline)
                            const Padding(
                              padding: EdgeInsets.only(top: 6),
                              child: Text(
                                'OFFLINE · BELUM TERKIRIM · Tindakan sistem tidak tersedia',
                                style: TextStyle(
                                  color: Color(0xFFC2410C),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          if (!isOffline && !canUseServerActions)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                'Tindakan server tersedia saat jaringan online dan Mode Penjualan bukan offline.',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .error,
                                    ),
                              ),
                            ),
                          const SizedBox(height: 10),
                          for (final item in transaction.items)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Text(
                                _formatTransactionItem(item),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          if (transaction.notes.trim().isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                'Catatan struk: ${transaction.notes}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          const SizedBox(height: 8),
                          Wrap(
                            alignment: WrapAlignment.end,
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              OutlinedButton.icon(
                                onPressed: !actionsEnabled
                                    ? null
                                    : () => Navigator.of(context).pop(
                                        OpenBillSelection(
                                          transaction: transaction,
                                          action: OpenBillAction.edit,
                                        ),
                                      ),
                                icon: const Icon(Icons.add_shopping_cart),
                                label: const Text('Tambah Produk'),
                              ),
                              FilledButton.icon(
                                onPressed: !actionsEnabled
                                    ? null
                                    : () => Navigator.of(context).pop(
                                        OpenBillSelection(
                                          transaction: transaction,
                                          action: OpenBillAction.pay,
                                        ),
                                      ),
                                icon: const Icon(Icons.payments_outlined),
                                label: const Text('Bayar'),
                              ),
                              TextButton.icon(
                                onPressed: !actionsEnabled
                                    ? null
                                    : () => Navigator.of(context).pop(
                                        OpenBillSelection(
                                          transaction: transaction,
                                          action: OpenBillAction.cancel,
                                        ),
                                      ),
                                icon: const Icon(Icons.cancel_outlined),
                                label: const Text('Batalkan'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Waktu tidak tersedia';
    return DateFormatter.formatDateTime(
      date.toLocal(),
      dateTimeSeparator: ', ',
      includeSeconds: true,
    );
  }

  String _formatTransactionItem(TransactionRecordItem item) {
    final variants = item.selectedVariants
        .map((variant) => '${variant.groupName}: ${variant.optionName}')
        .join(', ');
    final details = <String>[
      if (variants.isNotEmpty) variants,
      if (item.notes.trim().isNotEmpty) 'Catatan: ${item.notes.trim()}',
    ];
    return '• ${item.productName} × ${item.quantity}'
        '${details.isEmpty ? '' : ' (${details.join(' · ')})'}';
  }
}

class _OpenBillPaymentDialog extends StatefulWidget {
  const _OpenBillPaymentDialog({
    required this.transaction,
    required this.methods,
  });

  final TransactionRecord transaction;
  final List<CheckoutPaymentMethod> methods;

  @override
  State<_OpenBillPaymentDialog> createState() => _OpenBillPaymentDialogState();
}

class _OpenBillPaymentDialogState extends State<_OpenBillPaymentDialog> {
  late final TextEditingController _cashController;
  final _pinController = TextEditingController();
  late String _selectedCode;
  String? _errorMessage;

  CheckoutPaymentMethod get _selectedMethod =>
      widget.methods.firstWhere((method) => method.code == _selectedCode);

  @override
  void initState() {
    super.initState();
    _cashController = TextEditingController(
      text: widget.transaction.totalAmount.ceil().toString(),
    );
    _selectedCode = widget.methods.first.code;
  }

  @override
  void dispose() {
    _cashController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return Dialog(
      insetPadding: const EdgeInsets.all(20),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 560,
          maxHeight: size.height * .92,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Proses Pembayaran',
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Total Tagihan',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formatRupiah(widget.transaction.totalAmount),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Metode Pembayaran',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 10),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: widget.methods.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10,
                            childAspectRatio: 2.4,
                          ),
                      itemBuilder: (context, index) {
                        final method = widget.methods[index];
                        final selected = method.code == _selectedCode;
                        return Material(
                          color: selected
                              ? const Color(0xFFF5F8FF)
                              : Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => setState(() {
                              _selectedCode = method.code;
                              _errorMessage = null;
                            }),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: selected
                                      ? AppColors.primary
                                      : AppColors.border,
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    selected
                                        ? Icons.radio_button_checked
                                        : Icons.radio_button_off,
                                    color: selected
                                        ? AppColors.primary
                                        : AppColors.textSecondary,
                                    size: 19,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      method.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: selected
                                            ? AppColors.primary
                                            : AppColors.textPrimary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    if (_selectedMethod.isCash) ...[
                      const SizedBox(height: 20),
                      const Text(
                        'Uang Diterima (Rp)',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _cashController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(prefixText: 'Rp '),
                      ),
                    ],
                    const SizedBox(height: 20),
                    const Text(
                      'Otorisasi PIN (4 Digit)',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _pinController,
                      keyboardType: TextInputType.number,
                      obscureText: true,
                      maxLength: 4,
                      textAlign: TextAlign.center,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(4),
                      ],
                      decoration: const InputDecoration(
                        counterText: '',
                        hintText: '••••',
                      ),
                    ),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _errorMessage!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _submit,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                      child: const Text(
                        'Selesaikan Pembayaran',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _submit() {
    final pin = _pinController.text.trim();
    final paidAmount = _selectedMethod.isCash
        ? num.tryParse(_cashController.text.trim()) ?? 0
        : widget.transaction.totalAmount;
    if (pin.length != 4) {
      setState(() => _errorMessage = 'PIN harus terdiri dari 4 digit.');
      return;
    }
    if (_selectedMethod.isCash && paidAmount < widget.transaction.totalAmount) {
      setState(
        () => _errorMessage = 'Uang diterima kurang dari total tagihan.',
      );
      return;
    }
    Navigator.of(context).pop(
      OpenBillPaymentInput(
        paymentMethod: _selectedMethod.code,
        paidAmount: paidAmount,
        pin: pin,
      ),
    );
  }
}
