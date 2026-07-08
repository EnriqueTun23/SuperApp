import 'package:drift/drift.dart';

import '../../domain/entities/product.dart';
import '../../domain/entities/purchase_summary.dart';
import '../../domain/entities/shopping_item.dart';
import '../../domain/ports/shopping_repository.dart';
import '../database/app_database.dart';

class DriftShoppingRepository implements ShoppingRepository {
  DriftShoppingRepository(this._database);

  final AppDatabase _database;

  static final List<Product> _seedProducts = [
    const Product(
      id: 'leche',
      name: 'Leche',
      category: 'Lácteos',
      icon: '🥛',
      defaultQuantity: 1,
      defaultUnit: 'pza',
      estimatedPrice: 26,
    ),
    const Product(
      id: 'huevos',
      name: 'Huevos',
      category: 'Lácteos',
      icon: '🥚',
      defaultQuantity: 1,
      defaultUnit: 'docena',
      estimatedPrice: 38,
    ),
    const Product(
      id: 'pan',
      name: 'Pan de caja',
      category: 'Despensa',
      icon: '🍞',
      defaultQuantity: 1,
      defaultUnit: 'pza',
      estimatedPrice: 28.50,
    ),
  ];
  static final List<String> _seedShoppingItemIds = _seedProducts
      .take(8)
      .map((product) => 'item-${product.id}')
      .toList();

  @override
  Future<void> addItem(
    Product product,
    double quantity,
    String unit,
    String note,
  ) async {
    await _ensureSeeded();
    await _database.transaction(() async {
      await _database
          .into(_database.products)
          .insertOnConflictUpdate(_productCompanion(product));
      await _database
          .into(_database.shoppingItems)
          .insert(
            ShoppingItemsCompanion.insert(
              id: 'item-${DateTime.now().microsecondsSinceEpoch}',
              productId: product.id,
              quantity: quantity,
              unit: unit,
              note: Value(note),
              isNew: const Value(true),
              createdAt: DateTime.now(),
            ),
          );
    });
  }

  @override
  Future<void> clearCurrentPurchase() async {
    await _ensureSeeded();
    await _database.delete(_database.shoppingItems).go();
  }

  @override
  Future<void> deleteCatalogProduct(String productId) async {
    await _ensureSeeded();
    await _database.transaction(() async {
      await (_database.delete(
        _database.shoppingItems,
      )..where((row) => row.productId.equals(productId))).go();
      await (_database.delete(
        _database.purchaseSummaryItems,
      )..where((row) => row.productId.equals(productId))).go();
      await (_database.delete(
        _database.products,
      )..where((row) => row.id.equals(productId))).go();
    });
  }

  @override
  Future<void> deleteItem(String itemId) async {
    await _ensureSeeded();
    await (_database.delete(
      _database.shoppingItems,
    )..where((row) => row.id.equals(itemId))).go();
  }

  @override
  Future<List<Product>> getCatalogProducts() async {
    await _ensureSeeded();
    final rows = await (_database.select(
      _database.products,
    )..orderBy([(row) => OrderingTerm.asc(row.name)])).get();
    return rows.map(_productFromRow).toList();
  }

  @override
  Future<List<PurchaseSummary>> getHistory() async {
    await _ensureSeeded();
    final summaries = await (_database.select(
      _database.purchaseSummaries,
    )..orderBy([(row) => OrderingTerm.desc(row.createdAt)])).get();

    final result = <PurchaseSummary>[];
    for (final summary in summaries) {
      final items = await _getSummaryItems(summary.id);
      result.add(
        PurchaseSummary(
          id: summary.id,
          createdAt: summary.createdAt,
          total: summary.total,
          foundItems: items.where((item) => item.isPurchased).toList(),
          missingItems: items.where((item) => !item.isPurchased).toList(),
          storeName: summary.storeName,
          notes: summary.notes,
        ),
      );
    }
    return result;
  }

  @override
  Future<List<ShoppingItem>> getShoppingList() async {
    await _ensureSeeded();
    final query = _database.select(_database.shoppingItems).join([
      innerJoin(
        _database.products,
        _database.products.id.equalsExp(_database.shoppingItems.productId),
      ),
    ])..orderBy([OrderingTerm.asc(_database.shoppingItems.createdAt)]);

    final rows = await query.get();
    return rows.map((row) {
      final item = row.readTable(_database.shoppingItems);
      final product = row.readTable(_database.products);
      return ShoppingItem(
        id: item.id,
        product: _productFromRow(product),
        quantity: item.quantity,
        unit: item.unit,
        actualPrice: item.actualPrice,
        note: item.note,
        isPurchased: item.isPurchased,
        isNew: item.isNew,
      );
    }).toList();
  }

  @override
  Future<void> reorderItems(List<String> itemIds) async {
    await _ensureSeeded();
    final start = DateTime.now().subtract(Duration(days: itemIds.length));

    await _database.transaction(() async {
      for (var index = 0; index < itemIds.length; index += 1) {
        await (_database.update(
          _database.shoppingItems,
        )..where((row) => row.id.equals(itemIds[index]))).write(
          ShoppingItemsCompanion(
            createdAt: Value(start.add(Duration(milliseconds: index))),
          ),
        );
      }
    });
  }

  @override
  Future<PurchaseSummary> savePurchase(
    double total,
    String storeName,
    String notes,
  ) async {
    await _ensureSeeded();
    final items = await getShoppingList();
    final summary = PurchaseSummary(
      id: 'purchase-${DateTime.now().millisecondsSinceEpoch}',
      createdAt: DateTime.now(),
      total: total,
      foundItems: items.where((item) => item.isPurchased).toList(),
      missingItems: items.where((item) => !item.isPurchased).toList(),
      storeName: storeName,
      notes: notes,
    );

    await _database.transaction(() async {
      await _database
          .into(_database.purchaseSummaries)
          .insert(
            PurchaseSummariesCompanion.insert(
              id: summary.id,
              createdAt: summary.createdAt,
              total: total,
              storeName: Value(storeName),
              notes: Value(notes),
            ),
          );

      for (final item in items) {
        await _database
            .into(_database.purchaseSummaryItems)
            .insert(
              PurchaseSummaryItemsCompanion.insert(
                id: 'history-${DateTime.now().microsecondsSinceEpoch}-${item.id}',
                summaryId: summary.id,
                productId: item.product.id,
                quantity: item.quantity,
                unit: item.unit,
                actualPrice: Value(item.actualPrice),
                note: Value(item.note),
                wasPurchased: item.isPurchased,
              ),
            );
      }
    });

    return summary;
  }

  @override
  Future<void> togglePurchased(String itemId) async {
    await _ensureSeeded();
    final item = await (_database.select(
      _database.shoppingItems,
    )..where((row) => row.id.equals(itemId))).getSingleOrNull();
    if (item == null) return;

    await (_database.update(
      _database.shoppingItems,
    )..where((row) => row.id.equals(itemId))).write(
      ShoppingItemsCompanion(
        isPurchased: Value(!item.isPurchased),
        isNew: const Value(false),
      ),
    );
  }

  @override
  Future<void> updateItemDetails(
    String itemId,
    double quantity,
    String unit,
    double actualPrice,
  ) async {
    await _ensureSeeded();
    await (_database.update(
      _database.shoppingItems,
    )..where((row) => row.id.equals(itemId))).write(
      ShoppingItemsCompanion(
        quantity: Value(quantity),
        unit: Value(unit),
        actualPrice: Value(actualPrice),
        isNew: const Value(false),
      ),
    );
  }

  Future<void> _ensureSeeded() async {
    final existingProduct = await (_database.select(
      _database.products,
    )..limit(1)).getSingleOrNull();
    if (existingProduct != null) {
      await _removeSeededShoppingItems();
      return;
    }

    await _database.transaction(() async {
      for (final product in _seedProducts) {
        await _database
            .into(_database.products)
            .insert(
              _productCompanion(product),
              mode: InsertMode.insertOrIgnore,
            );
      }
    });
  }

  Future<void> _removeSeededShoppingItems() async {
    await (_database.delete(
      _database.shoppingItems,
    )..where((row) => row.id.isIn(_seedShoppingItemIds))).go();
  }

  Future<List<ShoppingItem>> _getSummaryItems(String summaryId) async {
    final query = _database.select(_database.purchaseSummaryItems).join([
      innerJoin(
        _database.products,
        _database.products.id.equalsExp(
          _database.purchaseSummaryItems.productId,
        ),
      ),
    ])..where(_database.purchaseSummaryItems.summaryId.equals(summaryId));

    final rows = await query.get();
    return rows.map((row) {
      final item = row.readTable(_database.purchaseSummaryItems);
      final product = row.readTable(_database.products);
      return ShoppingItem(
        id: item.id,
        product: _productFromRow(product),
        quantity: item.quantity,
        unit: item.unit,
        actualPrice: item.actualPrice,
        note: item.note,
        isPurchased: item.wasPurchased,
      );
    }).toList();
  }

  ProductsCompanion _productCompanion(Product product) {
    return ProductsCompanion.insert(
      id: product.id,
      name: product.name,
      category: product.category,
      icon: product.icon,
      defaultQuantity: product.defaultQuantity,
      defaultUnit: product.defaultUnit,
      estimatedPrice: product.estimatedPrice,
      imageBase64: Value(product.imageBase64),
      createdAt: DateTime.now(),
    );
  }

  Product _productFromRow(ProductRow row) {
    return Product(
      id: row.id,
      name: row.name,
      category: row.category,
      icon: row.icon,
      defaultQuantity: row.defaultQuantity,
      defaultUnit: row.defaultUnit,
      estimatedPrice: row.estimatedPrice,
      imageBase64: row.imageBase64,
    );
  }
}
