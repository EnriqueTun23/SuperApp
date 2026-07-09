import '../../domain/entities/product.dart';
import '../../domain/entities/purchase_summary.dart';
import '../../domain/entities/shopping_item.dart';
import '../../domain/ports/shopping_repository.dart';

class InMemoryShoppingRepository implements ShoppingRepository {
  InMemoryShoppingRepository();

  final List<Product> _catalog = [
    Product(
      id: 'leche',
      name: 'Leche',
      category: 'Lácteos',
      icon: '🥛',
      defaultQuantity: 1,
      defaultUnit: 'pza',
      estimatedPrice: 26,
    ),
    Product(
      id: 'huevos',
      name: 'Huevos',
      category: 'Lácteos',
      icon: '🥚',
      defaultQuantity: 1,
      defaultUnit: 'docena',
      estimatedPrice: 38,
    ),
    Product(
      id: 'pan',
      name: 'Pan de caja',
      category: 'Despensa',
      icon: '🍞',
      defaultQuantity: 1,
      defaultUnit: 'pza',
      estimatedPrice: 28.50,
    ),
  ];

  final List<ShoppingItem> _items = [];
  final List<PurchaseSummary> _history = [];

  @override
  Future<List<Product>> getCatalogProducts() async =>
      List.unmodifiable(_catalog);

  @override
  Future<List<PurchaseSummary>> getHistory() async =>
      List.unmodifiable(_history);

  @override
  Future<List<ShoppingItem>> getShoppingList() async =>
      List.unmodifiable(_items);

  @override
  Future<void> addItem(
    Product product,
    double quantity,
    String unit,
    String note,
  ) async {
    final catalogIndex = _catalog.indexWhere((item) => item.id == product.id);
    if (catalogIndex == -1) {
      _catalog.add(product);
    } else {
      _catalog[catalogIndex] = product;
    }

    _items.add(
      ShoppingItem(
        id: 'item-${DateTime.now().microsecondsSinceEpoch}',
        product: product,
        quantity: quantity,
        unit: unit,
        note: note,
        isNew: true,
      ),
    );
  }

  @override
  Future<void> clearCurrentPurchase() async {
    _items.clear();
  }

  @override
  Future<void> deleteCatalogProduct(String productId) async {
    _catalog.removeWhere((product) => product.id == productId);
    _items.removeWhere((item) => item.product.id == productId);

    for (var index = 0; index < _history.length; index += 1) {
      final summary = _history[index];
      _history[index] = PurchaseSummary(
        id: summary.id,
        createdAt: summary.createdAt,
        total: summary.total,
        foundItems: summary.foundItems
            .where((item) => item.product.id != productId)
            .toList(),
        missingItems: summary.missingItems
            .where((item) => item.product.id != productId)
            .toList(),
        storeName: summary.storeName,
        notes: summary.notes,
      );
    }
  }

  @override
  Future<void> deleteItem(String itemId) async {
    _items.removeWhere((item) => item.id == itemId);
  }

  @override
  Future<void> reorderItems(List<String> itemIds) async {
    final itemsById = {for (final item in _items) item.id: item};
    _items
      ..clear()
      ..addAll(itemIds.map((id) => itemsById[id]).whereType<ShoppingItem>());
  }

  @override
  Future<void> updateItemDetails(
    String itemId,
    double quantity,
    String unit,
    double actualPrice,
  ) async {
    final index = _items.indexWhere((item) => item.id == itemId);
    if (index == -1) return;

    _items[index] = _items[index].copyWith(
      quantity: quantity,
      unit: unit,
      actualPrice: actualPrice,
      isNew: false,
    );
  }

  @override
  Future<PurchaseSummary> savePurchase(
    double total,
    String storeName,
    String notes,
  ) async {
    final summary = PurchaseSummary(
      id: 'purchase-${DateTime.now().millisecondsSinceEpoch}',
      createdAt: DateTime.now(),
      total: total,
      foundItems: _items.where((item) => item.isPurchased).toList(),
      missingItems: _items.where((item) => !item.isPurchased).toList(),
      storeName: storeName,
      notes: notes,
    );
    _history.insert(0, summary);
    return summary;
  }

  @override
  Future<void> togglePurchased(String itemId) async {
    final index = _items.indexWhere((item) => item.id == itemId);
    if (index == -1) return;

    _items[index] = _items[index].copyWith(
      isPurchased: !_items[index].isPurchased,
      isNew: false,
    );
  }
}
