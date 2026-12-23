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
        'save removes purchased items and preserves immutable history after catalog changes',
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
        'save retains missing items in order and snapshots them independently',
        () async {
          final product = (await repository.getCatalogProducts()).first;
          await repository.addItem(product, 1.25, 'kg', 'pendiente');
          await repository.addItem(product, 1, 'pza', 'comprado');
          await repository.addItem(product, 2, 'pza', 'otro pendiente');
          final items = await repository.getShoppingList();
          await repository.updateItemDetails(
            items[1].id,
            1,
            'pza',
            20,
            isPurchased: true,
          );

          final summary = await repository.savePurchase(20, 'Tienda', '');
          final pending = await repository.getShoppingList();
          expect(pending.map((item) => item.id), [items[0].id, items[2].id]);
          expect(pending.every((item) => !item.isPurchased), isTrue);
          expect(pending.first.quantity, 1.25);
          expect(pending.first.unit, 'kg');
          expect(pending.first.note, 'pendiente');
          expect(summary.foundItems.single.note, 'comprado');
          expect(summary.missingItems.map((item) => item.note), [
            'pendiente',
            'otro pendiente',
          ]);

          await repository.updateItemDetails(
            pending.first.id,
            3,
            'kg',
            10,
            isPurchased: true,
          );
          await repository.savePurchase(30, 'Otra tienda', '');
          final original = (await repository.getHistory()).firstWhere(
            (purchase) => purchase.id == summary.id,
          );
          final historicalMissing = original.missingItems.firstWhere(
            (item) => item.note == 'pendiente',
          );
          expect(historicalMissing.isPurchased, isFalse);
          expect(historicalMissing.quantity, 1.25);
          expect(historicalMissing.actualPrice, 0);
          expect((await repository.getShoppingList()).single.id, items[2].id);
        },
      );

      test('save with no purchased items preserves the entire list', () async {
        final product = (await repository.getCatalogProducts()).first;
        await repository.addItem(product, 2, 'pza', 'pendiente');
        final item = (await repository.getShoppingList()).single;

        final summary = await repository.savePurchase(0, 'Tienda', '');

        expect(summary.foundItems, isEmpty);
        expect(summary.missingItems.single.product.id, product.id);
        expect((await repository.getShoppingList()).single.id, item.id);
        expect(
          (await repository.getHistory()).single.missingItems,
          hasLength(1),
        );
      });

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

  test(
    'SQLite rolls back summary and list when removing purchases fails',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repository = DriftShoppingRepository(db);
      await repository.addItem(
        (await repository.getCatalogProducts()).first,
        1,
        'pza',
        '',
      );
      final item = (await repository.getShoppingList()).single;
      await repository.updateItemDetails(
        item.id,
        1,
        'pza',
        20,
        isPurchased: true,
      );
      await repository.addItem(item.product, 2, 'pza', 'pendiente');
      await db.customStatement(
        "CREATE TRIGGER reject_clear BEFORE DELETE ON shopping_items BEGIN SELECT RAISE(ABORT, 'test failure'); END",
      );
      await expectLater(
        repository.savePurchase(20, 'Tienda', ''),
        throwsA(anything),
      );
      expect(await repository.getHistory(), isEmpty);
      final items = await repository.getShoppingList();
      expect(items, hasLength(2));
      expect(items.first.isPurchased, isTrue);
      expect(items.last.isPurchased, isFalse);
    },
  );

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
    await repository.updateItemDetails(
      order[1],
      1,
      'pza',
      20,
      isPurchased: true,
    );
    await repository.savePurchase(20, 'Tienda', '');
    await db.close();
    db = AppDatabase(NativeDatabase(file));
    repository = DriftShoppingRepository(db);
    expect((await repository.getShoppingList()).map((item) => item.id), [
      order[0],
      order[2],
    ]);
    expect((await repository.getHistory()).single.missingItems, hasLength(2));
    for (final product in products) {
      await repository.deleteCatalogProduct(product.id);
    }
    await db.close();
    db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    expect(await DriftShoppingRepository(db).getCatalogProducts(), isEmpty);
  });
}
