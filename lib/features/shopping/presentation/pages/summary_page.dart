import '../../domain/shopping_validation.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../application/shopping_scope.dart';
import '../atoms/primary_button.dart';
import '../molecules/purchase_summary_group.dart';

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
  String? _totalError;
  bool _totalWasInitialized = false;
  String _storeName = _storeOptions.first;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_totalWasInitialized || ShoppingScope.of(context).isLoading) return;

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
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: const TextStyle(
                      color: AppTheme.primary,
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                    ),
                    decoration: InputDecoration(
                      errorText: _totalError,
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
            isExpanded: true,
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
          PurchaseSummaryGroup(
            title: 'Articulos que SI hubo',
            color: AppTheme.primary,
            items: found,
            showPrices: true,
          ),
          const SizedBox(height: 16),
          PurchaseSummaryGroup(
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
            onPressed: controller.isBusy || controller.items.isEmpty
                ? null
                : () async {
                    final total = parseShoppingNumber(_totalController.text);
                    if (total == null) {
                      setState(() => _totalError = 'Ingresa un total válido');
                      return;
                    }
                    final saved = await controller.saveSummary(
                      total,
                      _storeName,
                      _notesController.text.trim(),
                    );
                    if (!saved || !context.mounted) return;
                    Navigator.of(context).popUntil((route) => route.isFirst);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Compra guardada en historial'),
                      ),
                    );
                  },
          ),
        ],
      ),
    );
  }
}
