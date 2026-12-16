import '../../domain/shopping_validation.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/shopping_item.dart';

class ShoppingItemDetails {
  const ShoppingItemDetails({
    required this.quantity,
    required this.actualPrice,
  });

  final double quantity;
  final double actualPrice;
}

Future<ShoppingItemDetails?> showShoppingItemDetailsDialog(
  BuildContext context, {
  required ShoppingItem item,
  required bool requirePrice,
}) {
  return showDialog<ShoppingItemDetails>(
    context: context,
    builder: (_) =>
        _ShoppingItemDetailsDialog(item: item, requirePrice: requirePrice),
  );
}

class _ShoppingItemDetailsDialog extends StatefulWidget {
  const _ShoppingItemDetailsDialog({
    required this.item,
    required this.requirePrice,
  });

  final ShoppingItem item;
  final bool requirePrice;

  @override
  State<_ShoppingItemDetailsDialog> createState() =>
      _ShoppingItemDetailsDialogState();
}

class _ShoppingItemDetailsDialogState
    extends State<_ShoppingItemDetailsDialog> {
  late final TextEditingController _quantityController;
  late final TextEditingController _priceController;
  String? _quantityError;
  String? _priceError;

  @override
  void initState() {
    super.initState();
    _quantityController = TextEditingController(
      text: _formatQuantity(widget.item.quantity),
    );
    _priceController = TextEditingController(
      text: widget.item.actualPrice > 0
          ? widget.item.actualPrice.toStringAsFixed(2)
          : '',
    );
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.item.product.name),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const ValueKey('item-quantity'),
            controller: _quantityController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Cantidad',
              errorText: _quantityError,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            key: const ValueKey('item-price'),
            controller: _priceController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Precio en tienda',
              prefixText: '\$',
              errorText: _priceError,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.primary,
            foregroundColor: const Color(0xFF061008),
          ),
          onPressed: _save,
          child: const Text('Guardar'),
        ),
      ],
    );
  }

  void _save() {
    final quantity = parseShoppingNumber(_quantityController.text);
    final price = parseShoppingNumber(_priceController.text);
    final hasQuantity = quantity != null && quantity > 0;
    final hasPrice = price != null && price > 0;

    if (!hasQuantity ||
        (widget.requirePrice && !hasPrice) ||
        (!widget.requirePrice &&
            _priceController.text.isNotEmpty &&
            price == null)) {
      setState(() {
        _quantityError = hasQuantity ? null : 'Revisa cantidad';
        _priceError = widget.requirePrice && !hasPrice
            ? 'Agrega el precio'
            : price == null && _priceController.text.isNotEmpty
            ? 'Revisa el precio'
            : null;
      });
      return;
    }

    Navigator.of(
      context,
    ).pop(ShoppingItemDetails(quantity: quantity, actualPrice: price ?? 0));
  }
}

String _formatQuantity(double value) {
  if (value == value.roundToDouble()) return value.toInt().toString();
  return value.toString();
}
