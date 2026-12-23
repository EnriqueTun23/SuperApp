import '../../domain/shopping_id.dart';
import '../seed_products.dart';
import '../../domain/shopping_validation.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/purchase_summary.dart';
import '../../domain/entities/shopping_item.dart';
import '../../domain/ports/shopping_repository.dart';

class InMemoryShoppingRepository implements ShoppingRepository {
  InMemoryShoppingRepository();

  final List<Product> _catalog = [...seedProducts];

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
    validateItem(quantity, unit, 0);
    if (product.name.trim().isEmpty) throw ArgumentError('Nombre obligatorio');
    final catalogIndex = _catalog.indexWhere((item) => item.id == product.id);
    if (catalogIndex == -1) {
      _catalog.add(product);
    } else {
      _catalog[catalogIndex] = product;
      for (var index = 0; index < _items.length; index++) {
        if (_items[index].product.id == product.id) {
          _items[index] = _items[index].copyWith(product: product);
        }
      }
    }

    _items.add(
      ShoppingItem(
        id: newShoppingId('item'),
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
  }

  @override
  Future<void> deleteItem(String itemId) async {
    _items.removeWhere((item) => item.id == itemId);
  }

  @override
  Future<void> reorderItems(List<String> itemIds) async {
    if (itemIds.length != _items.length ||
        itemIds.toSet().length != _items.length ||
        !itemIds.toSet().containsAll(_items.map((item) => item.id))) {
      throw ArgumentError('Orden incompleto');
    }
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
    double actualPrice, {
    bool? isPurchased,
  }) async {
    final index = _items.indexWhere((item) => item.id == itemId);
    if (index == -1) throw StateError('El artículo ya no existe');

    validateItem(
      quantity,
      unit,
      actualPrice,
      purchased: isPurchased ?? _items[index].isPurchased,
    );
    _items[index] = _items[index].copyWith(
      isPurchased: isPurchased,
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
    validateTotal(total);
    if (_items.isEmpty) throw StateError('La lista está vacía');
    final summary = PurchaseSummary(
      id: newShoppingId('purchase'),
      createdAt: DateTime.now(),
      total: total,
      foundItems: _items.where((item) => item.isPurchased).toList(),
      missingItems: _items.where((item) => !item.isPurchased).toList(),
      storeName: storeName,
      notes: notes,
    );
    _history.insert(0, summary);
    _items.removeWhere((item) => item.isPurchased);
    return summary;
  }

  @override
  Future<void> togglePurchased(String itemId) async {
    final index = _items.indexWhere((item) => item.id == itemId);
    if (index == -1) throw StateError('El artículo ya no existe');

    final item = _items[index];
    await updateItemDetails(
      item.id,
      item.quantity,
      item.unit,
      item.actualPrice,
      isPurchased: !item.isPurchased,
    );
  }
}
