import 'package:flutter/material.dart';
import 'package:kawula_pos/features/products/domain/entities/cart_item.dart';
import 'package:kawula_pos/features/products/presentation/pages/product_formatters.dart';
import 'package:kawula_pos/theme/app_colors.dart';

class CartLineItemCard extends StatelessWidget {
  const CartLineItemCard({
    super.key,
    required this.item,
    required this.onRemove,
    required this.onDecrement,
    required this.onIncrement,
    required this.onEditNotes,
    required this.onEditVariants,
  });

  final CartItem item;
  final VoidCallback onRemove;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final VoidCallback onEditNotes;
  final VoidCallback onEditVariants;

  @override
  Widget build(BuildContext context) => AnimatedSize(
    duration: const Duration(milliseconds: 220),
    curve: Curves.easeInOut,
    child: Container(
      key: ValueKey(item.selectionKey),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.product.name,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    if (item.selectedVariants.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          item.selectedVariants
                              .map(
                                (variant) =>
                                    '${variant.groupName}: ${variant.optionName}',
                              )
                              .join(', '),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.textSecondary),
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Hapus produk',
                visualDensity: VisualDensity.compact,
                onPressed: onRemove,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.danger,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${formatRupiah(item.unitPrice)} × ${item.quantity}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'Kurangi jumlah',
                visualDensity: VisualDensity.compact,
                onPressed: onDecrement,
                icon: const Icon(Icons.remove_rounded, size: 18),
              ),
              SizedBox(
                width: 40,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  transitionBuilder: (child, animation) =>
                      ScaleTransition(scale: animation, child: child),
                  child: Text(
                    '${item.quantity}',
                    key: ValueKey(item.quantity),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'Tambah jumlah',
                visualDensity: VisualDensity.compact,
                onPressed: onIncrement,
                icon: const Icon(Icons.add_rounded, size: 18),
              ),
            ],
          ),
          Wrap(
            spacing: 4,
            children: [
              if (item.product.variantGroups.isNotEmpty)
                TextButton.icon(
                  onPressed: onEditVariants,
                  icon: const Icon(Icons.tune_rounded, size: 19),
                  label: const Text('Ubah varian'),
                ),
              TextButton.icon(
                onPressed: onEditNotes,
                icon: const Icon(Icons.edit_note_rounded, size: 19),
                label: Text(
                  item.notes.isEmpty
                      ? 'Tambah catatan'
                      : 'Catatan: ${item.notes}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
