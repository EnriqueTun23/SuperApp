import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../application/shopping_scope.dart';
import '../../domain/entities/purchase_summary.dart';
import '../../domain/use_cases/history_projections.dart';
import '../molecules/purchase_summary_group.dart';

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = ShoppingScope.of(context);

    return DefaultTabController(
      length: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Text(
              'Historial',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ),
          const TabBar(
            tabs: [
              Tab(text: 'Tiendas'),
              Tab(text: 'Productos'),
            ],
          ),
          Expanded(
            child: AnimatedBuilder(
              animation: controller,
              builder: (context, _) {
                final stores = groupHistoryByStore(controller.history);
                final products = groupHistoryByProduct(controller.history);
                return TabBarView(
                  children: [
                    _StoreHistoryList(stores: stores),
                    _ProductHistoryList(products: products),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _StoreHistoryList extends StatelessWidget {
  const _StoreHistoryList({required this.stores});

  final List<StoreHistory> stores;

  @override
  Widget build(BuildContext context) {
    if (stores.isEmpty) {
      return const _EmptyHistory('Tus compras guardadas aparecerán aquí.');
    }
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: stores.length,
      itemBuilder: (context, index) {
        final store = stores[index];
        return _HistoryCard(
          child: ExpansionTile(
            leading: const Icon(Icons.storefront, color: AppTheme.primary),
            title: Text(store.name),
            subtitle: Text(
              '${store.purchases.length} ${store.purchases.length == 1 ? 'compra' : 'compras'}',
            ),
            childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            children: [
              for (final purchase in store.purchases)
                _HistorySummaryCard(summary: purchase),
            ],
          ),
        );
      },
    );
  }
}

class _ProductHistoryList extends StatelessWidget {
  const _ProductHistoryList({required this.products});

  final List<ProductPriceHistory> products;

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) {
      return const _EmptyHistory(
        'Los precios de los productos comprados aparecerán aquí.',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: products.length,
      itemBuilder: (context, index) {
        final product = products[index];
        return _HistoryCard(
          child: ExpansionTile(
            leading: const Icon(
              Icons.shopping_basket_outlined,
              color: AppTheme.primary,
            ),
            title: Text(product.name),
            subtitle: Text(
              'Precio por ${product.unit} · ${product.stores.length} ${product.stores.length == 1 ? 'tienda' : 'tiendas'}',
            ),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              for (final store in product.stores) _StorePriceRow(store: store),
            ],
          ),
        );
      },
    );
  }
}

class _StorePriceRow extends StatelessWidget {
  const _StorePriceRow({required this.store});

  final StorePriceHistory store;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      store.name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      'Último registro: ${_formatDate(store.latest.date)}',
                      style: const TextStyle(color: AppTheme.mutedText),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '\$${store.latest.price.toStringAsFixed(2)}',
                style: const TextStyle(
                  color: AppTheme.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          if (store.observations.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Anteriores: ${store.observations.skip(1).map((observation) => '${_formatDate(observation.date)} \$${observation.price.toStringAsFixed(2)}').join(' · ')}',
                style: const TextStyle(color: AppTheme.mutedText),
              ),
            ),
          const Divider(),
        ],
      ),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Text(message, textAlign: TextAlign.center),
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppTheme.surfaceHigh,
        borderRadius: BorderRadius.circular(8),
        clipBehavior: Clip.antiAlias,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: child,
        ),
      ),
    );
  }
}

class _HistorySummaryCard extends StatelessWidget {
  const _HistorySummaryCard({required this.summary});

  final PurchaseSummary summary;

  @override
  Widget build(BuildContext context) {
    return _HistoryCard(
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        leading: const Icon(Icons.receipt_long, color: AppTheme.primary),
        title: Text(
          _formatDate(summary.createdAt),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        subtitle: Text(
          '${summary.foundItems.length} encontrados · '
          '${summary.missingItems.length} faltantes',
          style: const TextStyle(color: AppTheme.mutedText),
        ),
        trailing: Text(
          '\$${summary.total.toStringAsFixed(2)}',
          style: const TextStyle(
            color: AppTheme.primary,
            fontWeight: FontWeight.w900,
          ),
        ),
        children: [
          PurchaseSummaryGroup(
            title: 'Artículos que SÍ hubo',
            color: AppTheme.primary,
            items: summary.foundItems,
            showPrices: true,
          ),
          const SizedBox(height: 12),
          PurchaseSummaryGroup(
            title: 'Artículos que NO hubo',
            color: AppTheme.danger,
            items: summary.missingItems,
          ),
          if (summary.notes.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Notas',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    summary.notes,
                    style: const TextStyle(color: AppTheme.mutedText),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

String _formatDate(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day/$month/${date.year}';
}
