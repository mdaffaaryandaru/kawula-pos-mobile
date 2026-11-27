import 'package:flutter/material.dart';
import 'package:kawula_pos/features/outlets/domain/entities/outlet.dart';
import 'package:kawula_pos/features/outlets/presentation/bloc/outlets_state.dart';
import 'package:kawula_pos/features/transactions/domain/entities/checkout.dart';
import 'package:kawula_pos/features/transactions/presentation/widgets/checkout_shared_widgets.dart';

class CartOutletAndTableFields extends StatelessWidget {
  const CartOutletAndTableFields({
    super.key,
    required this.selectedOutletId,
    required this.activeOutlets,
    required this.selectedOutlet,
    required this.shiftOutlet,
    required this.shiftOutletId,
    required this.shiftOutletName,
    required this.outletState,
    required this.isOfflineSales,
    required this.isOutletValid,
    required this.modeChangedWithOtherOutlet,
    required this.canUseShiftSnapshot,
    required this.onOutletChanged,
    required this.onResetOutlet,
    required this.onRetryOutlets,
    required this.tableNumber,
    required this.onTableNumberChanged,
  });

  final String? selectedOutletId;
  final List<Outlet> activeOutlets;
  final Outlet? selectedOutlet;
  final Outlet? shiftOutlet;
  final String? shiftOutletId;
  final String shiftOutletName;
  final OutletsState outletState;
  final bool isOfflineSales;
  final bool isOutletValid;
  final bool modeChangedWithOtherOutlet;
  final bool canUseShiftSnapshot;
  final ValueChanged<String> onOutletChanged;
  final VoidCallback onResetOutlet;
  final Future<void> Function()? onRetryOutlets;
  final String tableNumber;
  final ValueChanged<String> onTableNumberChanged;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 3,
          child: _OutletFieldSection(
            selectedOutletId: selectedOutletId,
            activeOutlets: activeOutlets,
            selectedOutlet: selectedOutlet,
            shiftOutlet: shiftOutlet,
            shiftOutletId: shiftOutletId,
            shiftOutletName: shiftOutletName,
            outletState: outletState,
            isOfflineSales: isOfflineSales,
            isOutletValid: isOutletValid,
            modeChangedWithOtherOutlet: modeChangedWithOtherOutlet,
            canUseShiftSnapshot: canUseShiftSnapshot,
            onOutletChanged: onOutletChanged,
            onResetOutlet: onResetOutlet,
            onRetryOutlets: onRetryOutlets,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: _TableNumberField(
            tableNumber: tableNumber,
            compact: constraints.maxWidth < 440,
            onChanged: onTableNumberChanged,
          ),
        ),
      ],
    ),
  );
}

class CartReceiptNotesField extends StatefulWidget {
  const CartReceiptNotesField({
    super.key,
    required this.notes,
    required this.onChanged,
  });

  final String notes;
  final ValueChanged<String> onChanged;

  @override
  State<CartReceiptNotesField> createState() => _CartReceiptNotesFieldState();
}

class _CartReceiptNotesFieldState extends State<CartReceiptNotesField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.notes);
  }

  @override
  void didUpdateWidget(CartReceiptNotesField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.notes != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.notes,
        selection: TextSelection.collapsed(offset: widget.notes.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: TextField(
        controller: _controller,
        maxLines: 3,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          labelText: 'Catatan Struk',
          hintText:
              'Contoh: Pesanan dibungkus, jangan menggunakan kantong plastik',
          alignLabelWithHint: true,
        ),
        onChanged: widget.onChanged,
      ),
    ),
  );
}

class CartNotesDialog extends StatefulWidget {
  const CartNotesDialog({super.key, required this.initialNotes});

  final String initialNotes;

  @override
  State<CartNotesDialog> createState() => _CartNotesDialogState();
}

class _CartNotesDialogState extends State<CartNotesDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialNotes);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Catatan produk'),
    content: TextField(
      controller: _controller,
      autofocus: true,
      maxLength: 200,
      maxLines: 3,
      decoration: const InputDecoration(hintText: 'Contoh: tanpa gula'),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _controller.text.trim()),
        child: const Text('Simpan'),
      ),
    ],
  );
}

class CartPaymentEstimate extends StatelessWidget {
  const CartPaymentEstimate({super.key, required this.amounts});

  final CheckoutAmountBreakdown amounts;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Estimasi Pembayaran',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          CheckoutAmountRow(label: 'Subtotal', amount: amounts.subtotal),
          if (amounts.discountAmount > 0)
            CheckoutAmountRow(
              label: 'Diskon produk',
              amount: -amounts.discountAmount,
            ),
          if (amounts.discountAmount > 0)
            CheckoutAmountRow(
              label: 'Subtotal setelah diskon',
              amount: amounts.taxableSubtotal,
            ),
          if (amounts.taxAmount != 0)
            CheckoutAmountRow(
              label: 'Pajak (${amounts.taxPercentage}%)',
              amount: amounts.taxAmount,
            ),
          if (amounts.serviceCharge != 0)
            CheckoutAmountRow(
              label: 'Biaya layanan',
              amount: amounts.serviceCharge,
            ),
          const Divider(height: 24),
          CheckoutAmountRow(
            label: 'Total estimasi',
            amount: amounts.totalAmount,
            isEmphasized: true,
          ),
        ],
      ),
    ),
  );
}

class _OutletFieldSection extends StatelessWidget {
  const _OutletFieldSection({
    required this.selectedOutletId,
    required this.activeOutlets,
    required this.selectedOutlet,
    required this.shiftOutlet,
    required this.shiftOutletId,
    required this.shiftOutletName,
    required this.outletState,
    required this.isOfflineSales,
    required this.isOutletValid,
    required this.modeChangedWithOtherOutlet,
    required this.canUseShiftSnapshot,
    required this.onOutletChanged,
    required this.onResetOutlet,
    required this.onRetryOutlets,
  });

  final String? selectedOutletId;
  final List<Outlet> activeOutlets;
  final Outlet? selectedOutlet;
  final Outlet? shiftOutlet;
  final String? shiftOutletId;
  final String shiftOutletName;
  final OutletsState outletState;
  final bool isOfflineSales;
  final bool isOutletValid;
  final bool modeChangedWithOtherOutlet;
  final bool canUseShiftSnapshot;
  final ValueChanged<String> onOutletChanged;
  final VoidCallback onResetOutlet;
  final Future<void> Function()? onRetryOutlets;

  @override
  Widget build(BuildContext context) {
    final outletField = _outletField();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        outletField,
        if (modeChangedWithOtherOutlet) ...[
          const SizedBox(height: 8),
          _OutletMessage(
            message: 'Mode penjualan berubah. Penjualan lokal harus menggunakan outlet shift aktif.',
            isError: true,
            action: TextButton(
              onPressed: onResetOutlet,
              child: const Text('Gunakan outlet shift'),
            ),
          ),
        ] else if (isOfflineSales) ...[
          const SizedBox(height: 8),
          _OutletMessage(
            message: 'Penjualan offline mengikuti outlet shift aktif.',
            isError: !isOutletValid,
          ),
        ] else if (!isOutletValid) ...[
          const SizedBox(height: 8),
          const _OutletMessage(
            message: 'Pilih outlet aktif sebelum melanjutkan checkout.',
            isError: true,
          ),
        ],
        if (outletState is OutletsLoaded &&
            shiftOutletId != null &&
            shiftOutlet == null) ...[
          const SizedBox(height: 4),
          const _OutletMessage(
            message: 'Outlet shift tidak tersedia atau sudah tidak aktif. Pilih outlet aktif untuk transaksi online.',
            isError: true,
          ),
        ],
        if (canUseShiftSnapshot) ...[
          const SizedBox(height: 4),
          const _OutletMessage(
            message: 'Daftar outlet tidak dapat dimuat. Transaksi offline mengikuti outlet pada shift tersimpan.',
            isError: false,
          ),
        ],
      ],
    );
  }

  Widget _outletField() {
    if (outletState is OutletsLoading) {
      return const InputDecorator(
        decoration: InputDecoration(labelText: 'Outlet'),
        child: LinearProgressIndicator(),
      );
    }
    if (outletState is OutletsFailure) {
      final failure = outletState as OutletsFailure;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InputDecorator(
            decoration: InputDecoration(
              labelText: 'Outlet',
              errorText: canUseShiftSnapshot ? null : failure.message,
            ),
            child: Text(
              canUseShiftSnapshot
                  ? (shiftOutletName.isNotEmpty
                        ? shiftOutletName
                        : shiftOutletId ?? 'Outlet shift tidak tersedia')
                  : 'Outlet belum dapat diverifikasi',
            ),
          ),
          if (onRetryOutlets != null)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onRetryOutlets,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba lagi'),
              ),
            ),
        ],
      );
    }
    if (activeOutlets.isEmpty) {
      return const InputDecorator(
        decoration: InputDecoration(
          labelText: 'Outlet',
          errorText: 'Tidak ada outlet aktif.',
        ),
        child: Text('Outlet tidak tersedia'),
      );
    }
    if (isOfflineSales && shiftOutlet == null) {
      return InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Outlet',
          errorText: 'Outlet shift tidak tersedia atau sudah tidak aktif.',
        ),
        child: Text(
          shiftOutletName.isNotEmpty
              ? shiftOutletName
              : shiftOutletId ?? 'Outlet tidak tersedia',
        ),
      );
    }
    return DropdownButtonFormField<String>(
      key: const ValueKey('cart-outlet-dropdown'),
      initialValue: selectedOutlet?.id,
      decoration: InputDecoration(
        labelText: 'Outlet',
        errorText: selectedOutlet == null && selectedOutletId != null
            ? 'Outlet terpilih tidak aktif.'
            : null,
      ),
      items: [
        for (final outlet in activeOutlets)
          DropdownMenuItem(
            value: outlet.id,
            child: Text(
              outlet.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      isExpanded: true,
      onChanged: isOfflineSales
          ? null
          : (outletId) {
              if (outletId != null) onOutletChanged(outletId);
            },
    );
  }
}

class _OutletMessage extends StatelessWidget {
  const _OutletMessage({
    required this.message,
    required this.isError,
    this.action,
  });

  final String message;
  final bool isError;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: isError
          ? Theme.of(context).colorScheme.errorContainer
          : Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(message, style: Theme.of(context).textTheme.bodySmall),
        ),
        ?action,
      ],
    ),
  );
}

class _TableNumberField extends StatefulWidget {
  const _TableNumberField({
    required this.tableNumber,
    required this.onChanged,
    this.compact = false,
  });

  final String tableNumber;
  final ValueChanged<String> onChanged;
  final bool compact;

  @override
  State<_TableNumberField> createState() => _TableNumberFieldState();
}

class _TableNumberFieldState extends State<_TableNumberField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.tableNumber);
  }

  @override
  void didUpdateWidget(_TableNumberField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.tableNumber != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.tableNumber,
        selection: TextSelection.collapsed(offset: widget.tableNumber.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _controller,
    textCapitalization: TextCapitalization.characters,
    decoration: InputDecoration(
      labelText: widget.compact ? 'No. Meja' : 'No. Meja (opsional)',
      hintText: widget.compact ? 'A1 / 12' : 'Contoh: A1 atau 12',
      prefixIcon: widget.compact ? null : const Icon(Icons.table_bar_outlined),
    ),
    onChanged: widget.onChanged,
  );
}
