import 'dart:convert';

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

    return Container(
      height: 72,
      decoration: BoxDecoration(
        color: AppTheme.surfaceHigh,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: item.isNew
              ? AppTheme.primary
              : Colors.white.withValues(alpha: 0.04),
        ),
      ),
      child: Row(
        children: [
          const SizedBox(width: 10),
          SizedBox(
            width: 32,
            child: Checkbox(
              value: item.isPurchased,
              onChanged: (_) => onToggle(),
              activeColor: AppTheme.primary,
              side: const BorderSide(color: AppTheme.mutedText),
            ),
          ),
          SizedBox(
            width: 42,
            child: _ProductAvatar(
              icon: product.icon,
              imageBase64: product.imageBase64,
            ),
          ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        product.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium?.copyWith(
                          decoration: item.isPurchased
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                    ),
                    if (item.isNew) ...[
                      const SizedBox(width: 8),
                      const _NewBadge(),
                    ],
                  ],
                ),
                Text(
                  _subtitle(product.category),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppTheme.mutedText,
                  ),
                ),
              ],
            ),
          ),
          if (showPrice)
            Padding(
              padding: EdgeInsets.only(right: trailing == null ? 14 : 8),
              child: Text('\$${totalPrice.toStringAsFixed(2)}'),
            ),
          if (!showPrice || trailing != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child:
                  trailing ??
                  const Icon(Icons.drag_handle, color: AppTheme.mutedText),
            ),
        ],
      ),
    );
  }

  String _formatQuantity(double value) {
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toStringAsFixed(1);
  }

  String _subtitle(String category) {
    final quantity = _formatQuantity(item.quantity);
    final price = item.actualPrice > 0
        ? ' · \$${item.actualPrice.toStringAsFixed(2)}'
        : '';
    return '$quantity · $category$price';
  }
}

class _ProductAvatar extends StatelessWidget {
  const _ProductAvatar({required this.icon, required this.imageBase64});

  final String icon;
  final String? imageBase64;

  @override
  Widget build(BuildContext context) {
    final image = imageBase64;
    if (image == null) {
      return Text(icon, style: const TextStyle(fontSize: 26));
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.memory(
        base64Decode(image),
        width: 34,
        height: 34,
        fit: BoxFit.cover,
      ),
    );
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
