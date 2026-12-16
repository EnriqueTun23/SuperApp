import '../atoms/product_image.dart';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/shopping_item.dart';

class PurchaseSummaryGroup extends StatelessWidget {
  const PurchaseSummaryGroup({
    super.key,
    required this.title,
    required this.color,
    required this.items,
    this.showPrices = false,
  });

  final String title;
  final Color color;
  final List<ShoppingItem> items;
  final bool showPrices;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceHigh,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.check_circle_outline, color: color, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '$title (${items.length})',
                  style: TextStyle(color: color, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (items.isEmpty)
            const Text('Sin articulos.')
          else
            ...items.map(
              (item) => Material(
                color: Colors.transparent,
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: ProductImage(
                    icon: item.product.icon,
                    imageBase64: item.product.imageBase64,
                  ),
                  title: Text(item.product.name),
                  subtitle: Text(_formatQuantity(item)),
                  trailing: showPrices
                      ? Text(
                          '\$${(item.quantity * item.actualPrice).toStringAsFixed(2)}',
                        )
                      : Icon(Icons.cancel, color: color, size: 18),
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _formatQuantity(ShoppingItem item) {
    final value = item.quantity;
    final quantity = value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toStringAsFixed(1);
    return '$quantity ${item.unit}';
  }
}
