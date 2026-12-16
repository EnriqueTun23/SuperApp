import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../application/shopping_scope.dart';
import '../../application/shopping_controller.dart';
import '../../domain/entities/shopping_item.dart';
import '../atoms/category_filter_chip.dart';
import '../atoms/primary_button.dart';
import '../atoms/round_icon_button.dart';
import '../molecules/app_search_field.dart';
import '../molecules/shopping_item_details_dialog.dart';
import '../organisms/list_section.dart';
import 'add_product_page.dart';
import 'buying_page.dart';

class ShoppingHomePage extends StatefulWidget {
  const ShoppingHomePage({super.key});

  @override
  State<ShoppingHomePage> createState() => _ShoppingHomePageState();
}

class _ShoppingHomePageState extends State<ShoppingHomePage> {
  final _searchController = TextEditingController();
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final query = ShoppingScope.of(context).query;
    if (_searchController.text != query) _searchController.text = query;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = ShoppingScope.of(context);

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Mi Lista',
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                        ),
                        RoundIconButton(
                          icon: Icons.settings_outlined,
                          tooltip: 'Ajustes',
                          onPressed: () =>
                              controller.selectTab(ShoppingTab.settings),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    AppSearchField(
                      hint: 'Buscar en mi lista...',
                      controller: _searchController,
                      onChanged: controller.setQuery,
                      trailing: Padding(
                        padding: const EdgeInsets.all(6),
                        child: RoundIconButton(
                          icon: Icons.add,
                          tooltip: 'Agregar producto',
                          filled: true,
                          onPressed: () => _openAddProduct(context),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: MediaQuery.textScalerOf(context).scale(22) + 20,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: controller.categories.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final category = controller.categories[index];
                          return CategoryFilterChip(
                            label: category,
                            selected: controller.selectedCategory == category,
                            onSelected: (_) =>
                                controller.selectCategory(category),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              sliver: SliverMainAxisGroup(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: _PurchasedTotal(total: controller.suggestedTotal),
                    ),
                  ),
                  ListSection(
                    title: 'Por comprar',
                    items: controller.pendingItems,
                    onToggle: (item) => _toggleItem(context, item),
                    onDelete: (item) => _deleteItem(context, item),
                    onReorder: (oldIndex, newIndex) => controller.reorderItems(
                      controller.pendingItems,
                      oldIndex,
                      newIndex,
                    ),
                  ),
                  ListSection(
                    title: 'Comprados',
                    items: controller.purchasedItems,
                    onToggle: (item) => _toggleItem(context, item),
                    onDelete: (item) => _moveToPending(context, item),
                    onReorder: (oldIndex, newIndex) => controller.reorderItems(
                      controller.purchasedItems,
                      oldIndex,
                      newIndex,
                    ),
                    onLongPress: (item) => _editPurchasedItem(context, item),
                    deleteTitle: 'Mover a Por comprar',
                    deleteActionLabel: 'Mover',
                    deleteConfirmationBuilder: (item) =>
                        '¿Quieres regresar "${item.product.name}" a Por comprar?',
                    showPrice: true,
                  ),
                  SliverToBoxAdapter(
                    child: Column(
                      children: [
                        const SizedBox(height: 12),
                        PrimaryButton(
                          label: 'Ir a comprar',
                          icon: Icons.shopping_cart_outlined,
                          onPressed: controller.items.isEmpty
                              ? null
                              : () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => const BuyingPage(),
                                    ),
                                  );
                                },
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Flujo: agrega articulos, marca lo comprado y guarda el resumen.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppTheme.mutedText),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  void _openAddProduct(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const AddProductPage()));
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

  Future<void> _deleteItem(BuildContext context, ShoppingItem item) async {
    await ShoppingScope.of(context).deleteItem(item.id);
  }

  Future<void> _moveToPending(BuildContext context, ShoppingItem item) async {
    if (!item.isPurchased) {
      await _deleteItem(context, item);
      return;
    }

    await ShoppingScope.of(context).togglePurchased(item.id);
  }

  Future<void> _editPurchasedItem(
    BuildContext context,
    ShoppingItem item,
  ) async {
    final controller = ShoppingScope.of(context);
    final details = await showShoppingItemDetailsDialog(
      context,
      item: item,
      requirePrice: true,
    );
    if (details == null) return;

    await controller.updateItemDetails(
      item.id,
      details.quantity,
      item.unit,
      details.actualPrice,
    );
  }
}

class _PurchasedTotal extends StatelessWidget {
  const _PurchasedTotal({required this.total});

  final double total;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceHigh,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withValues(alpha: 0.04)),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Icon(
            Icons.payments_outlined,
            color: AppTheme.primary,
            size: 22,
          ),
          Text(
            'Gastado hasta ahora',
            style: textTheme.bodyMedium?.copyWith(color: AppTheme.mutedText),
          ),
          Text(
            '\$${total.toStringAsFixed(2)}',
            style: textTheme.titleLarge?.copyWith(color: AppTheme.primary),
          ),
        ],
      ),
    );
  }
}
