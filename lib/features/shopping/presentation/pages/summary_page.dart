import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../application/shopping_scope.dart';
import '../../domain/entities/shopping_item.dart';
import '../atoms/primary_button.dart';

const _storeOptions = [
  'Neto',
  'Super Willis',
  'Bodega Ahorrera',
  'Dunosusa',
  'Chedraui',
  'Soriana',
  'Walmart',
  'Sams Club',
  'Mega',
  'Otro',
];

class SummaryPage extends StatefulWidget {
  const SummaryPage({super.key});

  @override
  State<SummaryPage> createState() => _SummaryPageState();
}

class _SummaryPageState extends State<SummaryPage> {
  final _totalController = TextEditingController();
  final _notesController = TextEditingController();
  bool _totalWasInitialized = false;
  String _storeName = _storeOptions.first;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_totalWasInitialized) return;

    _totalController.text = ShoppingScope.of(
      context,
    ).suggestedTotal.toStringAsFixed(2);
    _totalWasInitialized = true;
  }

  @override
  void dispose() {
    _totalController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = ShoppingScope.of(context);
    final found = controller.items.where((item) => item.isPurchased).toList();
    final missing = controller.items
        .where((item) => !item.isPurchased)
        .toList();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Resumen de compra'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppTheme.surfaceHigh,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _totalController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(
                      color: AppTheme.primary,
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Total gastado',
                      prefixText: '\$',
                      border: InputBorder.none,
                    ),
                  ),
                ),
                const Text('🛍️', style: TextStyle(fontSize: 54)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _storeName,
            items: _storeOptions
                .map(
                  (store) => DropdownMenuItem(value: store, child: Text(store)),
                )
                .toList(),
            onChanged: (value) {
              if (value == null) return;
              setState(() => _storeName = value);
            },
            decoration: const InputDecoration(labelText: 'Super'),
          ),
          const SizedBox(height: 16),
          _SummaryGroup(
            title: 'Articulos que SI hubo',
            color: AppTheme.primary,
            items: found,
            showPrices: true,
          ),
          const SizedBox(height: 16),
          _SummaryGroup(
            title: 'Articulos que NO hubo',
            color: AppTheme.danger,
            items: missing,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _notesController,
            minLines: 3,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Notas',
              hintText: 'Ej. Precios muy altos en la verdura...',
            ),
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'Guardar compra',
            onPressed: () async {
              final total = double.tryParse(_totalController.text) ?? 0;
              await controller.saveSummary(
                total,
                _storeName,
                _notesController.text.trim(),
              );
              await controller.clearPurchase();
              if (!context.mounted) return;
              Navigator.of(context).popUntil((route) => route.isFirst);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Compra guardada en historial')),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SummaryGroup extends StatelessWidget {
  const _SummaryGroup({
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
              Text(
                '$title (${items.length})',
                style: TextStyle(color: color, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (items.isEmpty)
            const Text('Sin articulos.')
          else
            ...items.map(
              (item) => ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: item.product.imageBase64 == null
                    ? Text(
                        item.product.icon,
                        style: const TextStyle(fontSize: 24),
                      )
                    : ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.memory(
                          base64Decode(item.product.imageBase64!),
                          width: 34,
                          height: 34,
                          fit: BoxFit.cover,
                        ),
                      ),
                title: Text(item.product.name),
                subtitle: Text(_formatQuantity(item.quantity)),
                trailing: showPrices
                    ? Text(
                        '\$${(item.quantity * item.actualPrice).toStringAsFixed(2)}',
                      )
                    : Icon(Icons.cancel, color: color, size: 18),
              ),
            ),
        ],
      ),
    );
  }

  String _formatQuantity(double value) {
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toStringAsFixed(1);
  }
}
