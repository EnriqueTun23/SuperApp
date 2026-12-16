import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../application/shopping_scope.dart';
import '../../domain/entities/shopping_item.dart';
import '../atoms/primary_button.dart';
import '../molecules/product_tile.dart';
import '../molecules/shopping_item_details_dialog.dart';
import 'summary_page.dart';

class BuyingPage extends StatelessWidget {
  const BuyingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = ShoppingScope.of(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Comprando'),
        centerTitle: true,
      ),
      body: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final progress = controller.items.isEmpty
              ? 0.0
              : controller.purchasedCount / controller.items.length;

          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.all(20),
                sliver: SliverList.list(
                  children: [
                    Text(
                      '${controller.purchasedCount} de ${controller.items.length} comprados',
                    ),
                    const SizedBox(height: 10),
                    LinearProgressIndicator(
                      value: progress,
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(999),
                      backgroundColor: Colors.white.withValues(alpha: 0.08),
                    ),
                    const SizedBox(height: 28),
                    Text(
                      'Por comprar',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList.builder(
                  itemCount: controller.items.length,
                  itemBuilder: (context, index) {
                    final item = controller.items[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: ProductTile(
                        item: item,
                        onToggle: () => _toggleItem(context, item),
                      ),
                    );
                  },
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.all(20),
                sliver: SliverList.list(
                  children: [
                    const SizedBox(height: 24),
                    PrimaryButton(
                      label: 'Finalizar compra',
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const SummaryPage(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Marca cada articulo mientras lo pones en el carrito.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _toggleItem(BuildContext context, ShoppingItem item) async {
    final controller = ShoppingScope.of(context);
    if (item.isPurchased) {
      await controller.togglePurchased(item.id);
      return;
    }

    final details = await showShoppingItemDetailsDialog(
      context,
      item: item,
      requirePrice: true,
    );
    if (details == null) return;

    await controller.purchaseItem(
      item.id,
      details.quantity,
      item.unit,
      details.actualPrice,
    );
  }
}
