import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/shopping_item.dart';
import '../molecules/product_tile.dart';

class ListSection extends StatelessWidget {
  const ListSection({
    required this.title,
    required this.items,
    required this.onToggle,
    required this.onDelete,
    this.showPrice = false,
    super.key,
  });

  final String title;
  final List<ShoppingItem> items;
  final ValueChanged<ShoppingItem> onToggle;
  final ValueChanged<ShoppingItem> onDelete;
  final bool showPrice;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              Text(
                '$title (${items.length})',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Spacer(),
              const Icon(Icons.keyboard_arrow_down),
            ],
          ),
        ),
        if (items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 18),
            child: Text('No hay articulos en esta seccion.'),
          )
        else
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Dismissible(
                key: ValueKey(item.id),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 18),
                  decoration: BoxDecoration(
                    color: AppTheme.danger,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.delete_outline, color: Colors.white),
                ),
                onDismissed: (_) => onDelete(item),
                child: ProductTile(
                  item: item,
                  onToggle: () => onToggle(item),
                  showPrice: showPrice,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
