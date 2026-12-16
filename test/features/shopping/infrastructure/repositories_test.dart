import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:super_mercado/features/shopping/domain/entities/product.dart';
import 'package:super_mercado/features/shopping/domain/ports/shopping_repository.dart';
import 'package:super_mercado/features/shopping/infrastructure/database/app_database.dart';
import 'package:super_mercado/features/shopping/infrastructure/repositories/drift_shopping_repository.dart';
import 'package:super_mercado/features/shopping/infrastructure/repositories/in_memory_shopping_repository.dart';

void main() {
  for (final sqlite in [false, true]) {
    group(sqlite ? 'SQLite' : 'Memory', () {
      late ShoppingRepository repository;
      AppDatabase? database;
      setUp(() {
        if (sqlite) {
          database = AppDatabase(NativeDatabase.memory());
          repository = DriftShoppingRepository(database!);
        } else {
          repository = InMemoryShoppingRepository();
        }
      });
      tearDown(() async => database?.close());

      test(
        'save clears current list and preserves immutable history after catalog changes',
        () async {
          final product = (await repository.getCatalogProducts()).first;
          await repository.addItem(product, 1.25, 'kg', 'nota');
          final item = (await repository.getShoppingList()).single;
          await repository.updateItemDetails(
            item.id,
            1.25,
            'kg',
            20,
            isPurchased: true,
          );
          await repository.savePurchase(25, 'Tienda', 'compra');
          expect(await repository.getShoppingList(), isEmpty);
          await repository.addItem(
            Product(
              id: product.id,
              name: 'Modificado',
              category: 'Otros',
              icon: '+',
              defaultQuantity: 1,
              defaultUnit: 'pza',
              estimatedPrice: 0,
            ),
            1,
            'pza',
            '',
          );
          expect(
            (await repository.getHistory())
                .single
                .foundItems
                .single
                .product
                .name,
            product.name,
          );
          await repository.deleteCatalogProduct(product.id);
          final summary = (await repository.getHistory()).single;
          expect(summary.foundItems.single.product.name, product.name);
          expect(summary.foundItems.single.quantity, 1.25);
          expect(summary.total, 25);
          expect(() => summary.foundItems.clear(), throwsUnsupportedError);
        },
      );

      test(
        'empty catalog stays empty and invalid quantities cannot be stored',
        () async {
          final catalog = await repository.getCatalogProducts();
          await expectLater(
            repository.addItem(catalog.first, double.infinity, 'pza', ''),
            throwsArgumentError,
          );
          for (final product in catalog) {
            await repository.deleteCatalogProduct(product.id);
          }
          expect(await repository.getCatalogProducts(), isEmpty);
          expect(await repository.getCatalogProducts(), isEmpty);
        },
      );

      test('reorder requires a permutation and preserves every item', () async {
        final product = (await repository.getCatalogProducts()).first;
        for (var i = 0; i < 3; i++) {
          await repository.addItem(product, 1, 'pza', '$i');
        }
        final items = await repository.getShoppingList();
        await expectLater(
          repository.reorderItems([items.first.id]),
          throwsArgumentError,
        );
        final order = items.reversed.map((item) => item.id).toList();
        await repository.reorderItems(order);
        expect(
          (await repository.getShoppingList()).map((item) => item.id),
          order,
        );
      });
    });
  }

  test('SQLite rolls back summary and list when clearing fails', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repository = DriftShoppingRepository(db);
    await repository.addItem(
      (await repository.getCatalogProducts()).first,
      1,
      'pza',
      '',
    );
    await db.customStatement(
      "CREATE TRIGGER reject_clear BEFORE DELETE ON shopping_items BEGIN SELECT RAISE(ABORT, 'test failure'); END",
    );
    await expectLater(
      repository.savePurchase(0, 'Tienda', ''),
      throwsA(anything),
    );
    expect(await repository.getHistory(), isEmpty);
    expect(await repository.getShoppingList(), hasLength(1));
  });

  test('order and empty catalog survive reopening a file', () async {
    final directory = await Directory.systemTemp.createTemp('shopping_test_');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/test.sqlite');
    var db = AppDatabase(NativeDatabase(file));
    var repository = DriftShoppingRepository(db);
    final products = await repository.getCatalogProducts();
    for (final product in products) {
      await repository.addItem(product, 1, 'pza', '');
    }
    final order = (await repository.getShoppingList()).reversed
        .map((item) => item.id)
        .toList();
    await repository.reorderItems(order);
    await db.close();
    db = AppDatabase(NativeDatabase(file));
    repository = DriftShoppingRepository(db);
    expect((await repository.getShoppingList()).map((item) => item.id), order);
    for (final product in products) {
      await repository.deleteCatalogProduct(product.id);
    }
    await db.close();
    db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    expect(await DriftShoppingRepository(db).getCatalogProducts(), isEmpty);
  });
}
