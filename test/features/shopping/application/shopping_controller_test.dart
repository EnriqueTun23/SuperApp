import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:super_mercado/features/shopping/domain/entities/product.dart';
import 'package:super_mercado/features/shopping/domain/shopping_validation.dart';
import 'package:super_mercado/features/shopping/infrastructure/repositories/in_memory_shopping_repository.dart';

import '../../../support/shopping_fixture.dart';

class ControlledRepository extends InMemoryShoppingRepository {
  bool failRead = false;
  Completer<void>? writeGate;
  int writes = 0;
  @override
  Future<List<Product>> getCatalogProducts() async {
    if (failRead) throw StateError('read failed');
    return super.getCatalogProducts();
  }

  @override
  Future<void> addItem(
    Product product,
    double quantity,
    String unit,
    String note,
  ) async {
    writes++;
    await writeGate?.future;
    await super.addItem(product, quantity, unit, note);
  }
}

void main() {
  test(
    'decimal validation rejects non-finite, negative and ambiguous values',
    () {
      expect(parseShoppingNumber(' 1,25 '), 1.25);
      expect(parseShoppingNumber('1.25'), 1.25);
      for (final value in ['NaN', 'Infinity', '-1', '', '1,000.50', '1e309']) {
        expect(parseShoppingNumber(value), isNull);
      }
    },
  );

  test(
    'totals, canonical filters and filtered reordering preserve hidden rows',
    () async {
      final repository = InMemoryShoppingRepository();
      final controller = createController(repository);
      addTearDown(controller.dispose);
      await waitForController(controller);
      final milk = controller.catalog.first;
      final bread = controller.catalog.last;
      await controller.addProduct(milk, 1.25, 'kg', '');
      await controller.addProduct(bread, 1, 'pza', '');
      await controller.addProduct(milk, 2, 'pza', '');
      final original = controller.items;
      controller.selectCategory('Lácteos');
      expect(controller.pendingItems, hasLength(2));
      await controller.reorderItems(controller.pendingItems, 0, 1);
      expect(controller.items.map((item) => item.id), [
        original[2].id,
        original[1].id,
        original[0].id,
      ]);
      await controller.purchaseItem(original[0].id, 1.25, 'kg', 20);
      expect(controller.suggestedTotal, 25);
      expect(controller.purchasedCount, 1);
      expect(() => controller.items.clear(), throwsUnsupportedError);
      controller.setQuery('sin coincidencias');
      expect(await controller.saveSummary(24.50, 'Tienda', ''), isTrue);
      expect(controller.items.map((item) => item.id), [
        original[2].id,
        original[1].id,
      ]);
      expect(controller.pendingItems, hasLength(2));
      expect(controller.purchasedItems, isEmpty);
      expect(controller.suggestedTotal, 0);
      expect(controller.selectedCategory, 'Todos');
      expect(controller.query, isEmpty);
      expect(controller.history.single.total, 24.50);
      expect(controller.history.single.missingItems, hasLength(2));
    },
  );

  test('read failure preserves data and retry recovers', () async {
    final repository = ControlledRepository();
    final controller = createController(repository);
    addTearDown(controller.dispose);
    await waitForController(controller);
    repository.failRead = true;
    await controller.refresh();
    expect(controller.error, isNotNull);
    expect(controller.isLoading, isFalse);
    expect(controller.catalog, hasLength(3));
    repository.failRead = false;
    await controller.refresh();
    expect(controller.error, isNull);
  });

  test(
    'duplicate writes are rejected and disposing during a write is safe',
    () async {
      final repository = ControlledRepository();
      final controller = createController(repository);
      await waitForController(controller);
      repository.writeGate = Completer<void>();
      final product = controller.catalog.first;
      final first = controller.addProduct(product, 1, 'pza', '');
      expect(await controller.addProduct(product, 1, 'pza', ''), isFalse);
      controller.dispose();
      repository.writeGate!.complete();
      expect(await first, isTrue);
      expect(repository.writes, 1);
    },
  );

  test(
    'committed save is successful even if the following read fails',
    () async {
      final repository = ControlledRepository();
      final controller = createController(repository);
      addTearDown(controller.dispose);
      await waitForController(controller);
      await controller.addProduct(controller.catalog.first, 1, 'pza', '');
      final missing = controller.items.single;
      await controller.addProduct(controller.catalog.last, 1, 'pza', '');
      await controller.purchaseItem(controller.items.last.id, 1, 'pza', 20);
      repository.failRead = true;
      expect(await controller.saveSummary(20, 'Tienda', ''), isTrue);
      expect(controller.items.single.id, missing.id);
      expect(controller.pendingItems.single.id, missing.id);
      expect(controller.purchasedItems, isEmpty);
      expect(controller.history, hasLength(1));
      expect(controller.error, isNotNull);
    },
  );
}
