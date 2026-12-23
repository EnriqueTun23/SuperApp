import '../../domain/shopping_id.dart';
import 'package:drift/drift.dart';

import '../../domain/entities/product.dart';
import '../../domain/entities/purchase_summary.dart';
import '../../domain/entities/shopping_item.dart';
import '../../domain/ports/shopping_repository.dart';
import '../database/app_database.dart';
import '../product_snapshot.dart';
import '../../domain/shopping_validation.dart';

class DriftShoppingRepository implements ShoppingRepository {
  DriftShoppingRepository(this._database);

  final AppDatabase _database;

  @override
  Future<void> addItem(
    Product product,
    double quantity,
    String unit,
    String note,
  ) async {
    validateItem(quantity, unit, 0);
    if (product.name.trim().isEmpty) throw ArgumentError('Nombre obligatorio');
    await _database.transaction(() async {
      final current =
          await (_database.select(_database.shoppingItems)
                ..orderBy([(row) => OrderingTerm.desc(row.position)])
                ..limit(1))
              .getSingleOrNull();
      await _database
          .into(_database.products)
          .insertOnConflictUpdate(_productCompanion(product));
      await _database
          .into(_database.shoppingItems)
          .insert(
            ShoppingItemsCompanion.insert(
              id: newShoppingId('item'),
              productId: product.id,
              position: Value((current?.position ?? -1) + 1),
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
    await _database.delete(_database.shoppingItems).go();
  }

  @override
  Future<void> deleteCatalogProduct(String productId) async {
    await _database.transaction(() async {
      await (_database.delete(
        _database.shoppingItems,
      )..where((row) => row.productId.equals(productId))).go();
      await (_database.delete(
        _database.products,
      )..where((row) => row.id.equals(productId))).go();
    });
  }

  @override
  Future<void> deleteItem(String itemId) async {
    await (_database.delete(
      _database.shoppingItems,
    )..where((row) => row.id.equals(itemId))).go();
  }

  @override
  Future<List<Product>> getCatalogProducts() async {
    final rows = await (_database.select(
      _database.products,
    )..orderBy([(row) => OrderingTerm.asc(row.name)])).get();
    return rows.map(_productFromRow).toList();
  }

  @override
  Future<List<PurchaseSummary>> getHistory() async {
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
    final query =
        _database.select(_database.shoppingItems).join([
          innerJoin(
            _database.products,
            _database.products.id.equalsExp(_database.shoppingItems.productId),
          ),
        ])..orderBy([
          OrderingTerm.asc(_database.shoppingItems.position),
          OrderingTerm.asc(_database.shoppingItems.id),
        ]);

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
    await _database.transaction(() async {
      final current = await getShoppingList();
      if (itemIds.toSet().length != current.length ||
          itemIds.length != current.length ||
          !itemIds.toSet().containsAll(current.map((item) => item.id))) {
        throw ArgumentError('Orden incompleto');
      }
      for (var index = 0; index < itemIds.length; index += 1) {
        await (_database.update(_database.shoppingItems)
              ..where((row) => row.id.equals(itemIds[index])))
            .write(ShoppingItemsCompanion(position: Value(index)));
      }
    });
  }

  @override
  Future<PurchaseSummary> savePurchase(
    double total,
    String storeName,
    String notes,
  ) async {
    validateTotal(total);
    return _database.transaction(() async {
      final items = await getShoppingList();
      if (items.isEmpty) throw StateError('La lista está vacía');
      final summary = PurchaseSummary(
        id: newShoppingId('purchase'),
        createdAt: DateTime.now(),
        total: total,
        foundItems: items.where((item) => item.isPurchased).toList(),
        missingItems: items.where((item) => !item.isPurchased).toList(),
        storeName: storeName,
        notes: notes,
      );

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
                productSnapshot: encodeProduct(item.product),
                quantity: item.quantity,
                unit: item.unit,
                actualPrice: Value(item.actualPrice),
                note: Value(item.note),
                wasPurchased: item.isPurchased,
              ),
            );
      }
      await (_database.delete(
        _database.shoppingItems,
      )..where((row) => row.isPurchased.equals(true))).go();
      return summary;
    });
  }

  @override
  Future<void> togglePurchased(String itemId) async {
    await _database.transaction(() async {
      final item = await (_database.select(
        _database.shoppingItems,
      )..where((row) => row.id.equals(itemId))).getSingle();
      await updateItemDetails(
        item.id,
        item.quantity,
        item.unit,
        item.actualPrice,
        isPurchased: !item.isPurchased,
      );
    });
  }

  @override
  Future<void> updateItemDetails(
    String itemId,
    double quantity,
    String unit,
    double actualPrice, {
    bool? isPurchased,
  }) async {
    await _database.transaction(() async {
      final current = await (_database.select(
        _database.shoppingItems,
      )..where((row) => row.id.equals(itemId))).getSingle();
      validateItem(
        quantity,
        unit,
        actualPrice,
        purchased: isPurchased ?? current.isPurchased,
      );
      await (_database.update(
        _database.shoppingItems,
      )..where((row) => row.id.equals(itemId))).write(
        ShoppingItemsCompanion(
          quantity: Value(quantity),
          unit: Value(unit),
          actualPrice: Value(actualPrice),
          isPurchased: isPurchased == null
              ? const Value.absent()
              : Value(isPurchased),
          isNew: const Value(false),
        ),
      );
    });
  }

  Future<List<ShoppingItem>> _getSummaryItems(String summaryId) async {
    final rows =
        await (_database.select(_database.purchaseSummaryItems)
              ..where((row) => row.summaryId.equals(summaryId))
              ..orderBy([(row) => OrderingTerm.asc(row.id)]))
            .get();
    return rows
        .map(
          (item) => ShoppingItem(
            id: item.id,
            product: decodeProduct(item.productSnapshot),
            quantity: item.quantity,
            unit: item.unit,
            actualPrice: item.actualPrice,
            note: item.note,
            isPurchased: item.wasPurchased,
          ),
        )
        .toList();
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
