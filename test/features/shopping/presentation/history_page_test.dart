import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:super_mercado/core/theme/app_theme.dart';
import 'package:super_mercado/features/shopping/application/shopping_scope.dart';
import 'package:super_mercado/features/shopping/domain/entities/product.dart';
import 'package:super_mercado/features/shopping/domain/entities/purchase_summary.dart';
import 'package:super_mercado/features/shopping/domain/entities/shopping_item.dart';
import 'package:super_mercado/features/shopping/infrastructure/repositories/in_memory_shopping_repository.dart';
import 'package:super_mercado/features/shopping/presentation/pages/history_page.dart';

import '../../../support/shopping_fixture.dart';

const _product = Product(
  id: 'rice',
  name: 'Arroz',
  category: 'Abarrotes',
  icon: '🍚',
  defaultQuantity: 1,
  defaultUnit: 'kg',
  estimatedPrice: 0,
);

PurchaseSummary _purchase(String id, int day, String store, double price) =>
    PurchaseSummary(
      id: id,
      createdAt: DateTime(2026, 1, day),
      total: price,
      storeName: store,
      foundItems: [
        ShoppingItem(
          id: id,
          product: _product,
          quantity: 1,
          unit: 'kg',
          actualPrice: price,
          isPurchased: true,
        ),
      ],
      missingItems: [],
    );

class _HistoryRepository extends InMemoryShoppingRepository {
  @override
  Future<List<PurchaseSummary>> getHistory() async => [
    _purchase('new', 3, 'Neto', 24),
    _purchase('other', 2, 'Walmart', 22),
    _purchase('old', 1, 'Neto', 20),
  ];
}

void main() {
  testWidgets('switches from store purchases to product prices by store', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = createController(_HistoryRepository());
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      ShoppingScope(
        controller: controller,
        child: MaterialApp(
          theme: AppTheme.dark(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(2)),
            child: child!,
          ),
          home: const Scaffold(body: HistoryPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tiendas'), findsOneWidget);
    expect(find.text('Productos'), findsOneWidget);
    expect(find.text('Neto'), findsOneWidget);
    await tester.tap(find.text('Neto'));
    await tester.pumpAndSettle();
    expect(find.text('03/01/2026'), findsOneWidget);

    await tester.tap(find.text('Productos'));
    await tester.pumpAndSettle();
    expect(find.text('Arroz'), findsOneWidget);
    await tester.tap(find.text('Arroz'));
    await tester.pumpAndSettle();
    expect(find.text('\$24.00'), findsOneWidget);
    expect(find.text('\$22.00'), findsOneWidget);
    expect(find.textContaining('01/01/2026 \$20.00'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
