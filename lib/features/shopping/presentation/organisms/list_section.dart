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
    required this.onReorder,
    this.onLongPress,
    this.deleteTitle = 'Quitar articulo',
    this.deleteActionLabel = 'Quitar',
    this.deleteConfirmationBuilder,
    this.showPrice = false,
    super.key,
  });

  final String title;
  final List<ShoppingItem> items;
  final ValueChanged<ShoppingItem> onToggle;
  final Future<void> Function(ShoppingItem) onDelete;
  final void Function(int oldIndex, int newIndex) onReorder;
  final ValueChanged<ShoppingItem>? onLongPress;
  final String deleteTitle;
  final String deleteActionLabel;
  final String Function(ShoppingItem item)? deleteConfirmationBuilder;
  final bool showPrice;

  @override
  Widget build(BuildContext context) {
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '$title (${items.length})',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const Icon(Icons.keyboard_arrow_down),
              ],
            ),
          ),
        ),
        if (items.isEmpty)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: Text('No hay articulos en esta seccion.'),
            ),
          )
        else
          SliverReorderableList(
            itemCount: items.length,
            onReorderItem: onReorder,
            proxyDecorator: (child, _, animation) {
              return AnimatedBuilder(
                animation: animation,
                builder: (context, child) {
                  return Material(
                    color: Colors.transparent,
                    elevation: 6 * animation.value,
                    borderRadius: BorderRadius.circular(8),
                    child: child,
                  );
                },
                child: child,
              );
            },
            itemBuilder: (context, index) {
              final item = items[index];

              return Padding(
                key: ValueKey(item.id),
                padding: const EdgeInsets.only(bottom: 8),
                child: Dismissible(
                  key: ValueKey('dismiss-${item.id}'),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 18),
                    decoration: BoxDecoration(
                      color: AppTheme.danger,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.delete_outline,
                      color: Colors.white,
                    ),
                  ),
                  confirmDismiss: (_) async {
                    if (await _confirmDelete(context, item)) {
                      await onDelete(item);
                    }
                    return false;
                  },
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onLongPress: onLongPress == null
                        ? null
                        : () => onLongPress!(item),
                    child: ProductTile(
                      item: item,
                      onToggle: () => onToggle(item),
                      showPrice: showPrice,
                      trailing: ReorderableDragStartListener(
                        index: index,
                        child: const Tooltip(
                          message: 'Acomodar',
                          child: Icon(
                            Icons.drag_handle,
                            color: AppTheme.mutedText,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  Future<bool> _confirmDelete(BuildContext context, ShoppingItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(deleteTitle),
          content: Text(
            deleteConfirmationBuilder?.call(item) ??
                '¿Seguro que quieres quitar "${item.product.name}" de la lista?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppTheme.danger),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(deleteActionLabel),
            ),
          ],
        );
      },
    );

    return confirmed ?? false;
  }
}
