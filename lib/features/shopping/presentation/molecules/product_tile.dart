import '../atoms/product_image.dart';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/shopping_item.dart';

class ProductTile extends StatelessWidget {
  const ProductTile({
    required this.item,
    required this.onToggle,
    this.showPrice = false,
    this.trailing,
    super.key,
  });

  final ShoppingItem item;
  final VoidCallback onToggle;
  final bool showPrice;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final product = item.product;
    final textTheme = Theme.of(context).textTheme;
    final totalPrice = item.quantity * item.actualPrice;

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact =
            constraints.maxWidth < 400 ||
            MediaQuery.textScalerOf(context).scale(14) > 21;
        return Container(
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            color: AppTheme.surfaceHigh,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: item.isNew
                  ? AppTheme.primary
                  : Colors.white.withValues(alpha: .04),
            ),
          ),
          child: Row(
            children: [
              Checkbox(
                value: item.isPurchased,
                onChanged: (_) => onToggle(),
                activeColor: AppTheme.primary,
                side: const BorderSide(color: AppTheme.mutedText),
              ),
              SizedBox(
                width: 38,
                child: ProductImage(
                  icon: product.icon,
                  imageBase64: product.imageBase64,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(
                        decoration: item.isPurchased
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    Text(
                      _subtitle(product.category),
                      style: textTheme.bodySmall?.copyWith(
                        color: AppTheme.mutedText,
                      ),
                    ),
                    if (item.isNew) const _NewBadge(),
                    if (showPrice && compact)
                      Text('\$${totalPrice.toStringAsFixed(2)}'),
                  ],
                ),
              ),
              if (showPrice && !compact)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text('\$${totalPrice.toStringAsFixed(2)}'),
                ),
              if (trailing != null) SizedBox(width: 40, child: trailing),
            ],
          ),
        );
      },
    );
  }

  String _formatQuantity(double value) {
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toString();
  }

  String _subtitle(String category) {
    final quantity = _formatQuantity(item.quantity);
    final price = item.actualPrice > 0
        ? ' · \$${item.actualPrice.toStringAsFixed(2)}'
        : '';
    return '$quantity · $category$price';
  }
}

class _NewBadge extends StatelessWidget {
  const _NewBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppTheme.primary,
        borderRadius: BorderRadius.circular(999),
      ),
      child: const Text(
        'NUEVO',
        style: TextStyle(
          color: Color(0xFF061008),
          fontSize: 10,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}
