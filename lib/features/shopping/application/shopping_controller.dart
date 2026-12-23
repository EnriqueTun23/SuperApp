import '../domain/shopping_id.dart';
import 'package:flutter/foundation.dart';
import '../domain/product_categories.dart';
import '../domain/shopping_validation.dart';

import '../domain/entities/product.dart';
import '../domain/entities/purchase_summary.dart';
import '../domain/entities/shopping_item.dart';
import '../domain/use_cases/shopping_use_cases.dart';

enum ShoppingTab { list, history, settings }

class ShoppingController extends ChangeNotifier {
  ShoppingController(
    this._getCatalogProducts,
    this._getShoppingList,
    this._getHistory,
    this._addShoppingItem,
    this._deleteCatalogProduct,
    this._togglePurchasedItem,
    this._deleteShoppingItem,
    this._reorderShoppingItems,
    this._updateShoppingItemDetails,
    this._savePurchase,
    this._clearCurrentPurchase,
  ) {
    refresh();
  }

  final GetCatalogProducts _getCatalogProducts;
  final GetShoppingList _getShoppingList;
  final GetHistory _getHistory;
  final AddShoppingItem _addShoppingItem;
  final DeleteCatalogProduct _deleteCatalogProduct;
  final TogglePurchasedItem _togglePurchasedItem;
  final DeleteShoppingItem _deleteShoppingItem;
  final ReorderShoppingItems _reorderShoppingItems;
  final UpdateShoppingItemDetails _updateShoppingItemDetails;
  final SavePurchase _savePurchase;
  final ClearCurrentPurchase _clearCurrentPurchase;

  List<Product> _catalog = [];
  List<ShoppingItem> _items = [];
  List<PurchaseSummary> _history = [];
  PurchaseSummary? _lastSummary;
  ShoppingTab _selectedTab = ShoppingTab.list;
  String _selectedCategory = 'Todos';
  String _query = '';
  bool _isLoading = false;
  bool _isBusy = false;
  bool _disposed = false;
  String? _error;

  List<Product> get catalog => List.unmodifiable(_catalog);
  List<ShoppingItem> get items => List.unmodifiable(_items);
  List<PurchaseSummary> get history => List.unmodifiable(_history);
  PurchaseSummary? get lastSummary => _lastSummary;
  ShoppingTab get selectedTab => _selectedTab;
  String get selectedCategory => _selectedCategory;
  String get query => _query;
  bool get isLoading => _isLoading;
  bool get isBusy => _isBusy || _isLoading;
  String? get error => _error;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> _load() async {
    final catalog = await _getCatalogProducts();
    final items = await _getShoppingList();
    final history = await _getHistory();
    if (_disposed) return;
    _catalog = catalog;
    _items = items;
    _history = history;
    if (!categories.contains(_selectedCategory)) _selectedCategory = 'Todos';
  }

  Future<bool> _run(Future<void> Function() operation) async {
    if (_disposed || isBusy) return false;
    _isBusy = true;
    _error = null;
    _notify();
    try {
      await operation();
      // Keep writes serialized until the state refresh has completed.
      try {
        await _load();
      } catch (_) {
        _error =
            'El cambio se guardó, pero no se pudo actualizar la vista. Reintenta la carga.';
      }
      return true;
    } catch (_) {
      _error = 'No se pudo guardar el cambio. Inténtalo de nuevo.';
      return false;
    } finally {
      _isBusy = false;
      _notify();
    }
  }

  List<String> get categories {
    final values = catalog
        .map((product) => canonicalCategory(product.category))
        .toSet()
        .toList();
    return ['Todos', ...values];
  }

  List<ShoppingItem> get pendingItems {
    return _filterItems(items.where((item) => !item.isPurchased));
  }

  List<ShoppingItem> get purchasedItems {
    return _filterItems(items.where((item) => item.isPurchased));
  }

  int get purchasedCount => items.where((item) => item.isPurchased).length;

  double get suggestedTotal {
    return items
        .where((item) => item.isPurchased)
        .fold(0, (total, item) => total + item.quantity * item.actualPrice);
  }

  List<Product> searchCatalog(String value) {
    final normalized = value.trim().toLowerCase();
    if (normalized.isEmpty) {
      final popular = [...catalog]
        ..sort((a, b) {
          final aIsManual = a.id.startsWith('manual-');
          final bIsManual = b.id.startsWith('manual-');
          if (aIsManual != bIsManual) return aIsManual ? -1 : 1;
          return a.name.compareTo(b.name);
        });
      return popular;
    }
    return catalog
        .where((product) => product.name.toLowerCase().contains(normalized))
        .toList();
  }

  Future<bool> addProduct(
    Product product,
    double quantity,
    String unit,
    String note,
  ) => _run(() => _addShoppingItem(product, quantity, unit, note));

  Future<bool> deleteCatalogProduct(String productId) =>
      _run(() => _deleteCatalogProduct(productId));

  Future<bool> clearPurchase() => _run(() async {
    await _clearCurrentPurchase();
    _items = [];
    _selectedCategory = 'Todos';
    _query = '';
  });

  Product createManualProduct({
    required String name,
    required String category,
    required double quantity,
    required String unit,
    String note = '',
    String? imageBase64,
  }) {
    validateItem(quantity, unit, 0);
    if (name.trim().isEmpty) throw ArgumentError('Nombre obligatorio');
    return Product(
      id: newShoppingId('manual'),
      name: name,
      category: canonicalCategory(category),
      icon: categoryIcon(category),
      defaultQuantity: quantity,
      defaultUnit: unit,
      estimatedPrice: 0,
      imageBase64: imageBase64,
    );
  }

  Future<void> refresh() async {
    if (_disposed || isBusy) return;
    _isLoading = true;
    _error = null;
    _notify();
    try {
      await _load();
    } catch (_) {
      _error = 'No se pudieron cargar los datos. Reintenta la carga.';
    } finally {
      _isLoading = false;
      _notify();
    }
  }

  Future<bool> saveSummary(double total, String storeName, String notes) =>
      _run(() async {
        _lastSummary = await _savePurchase(total, storeName, notes);
        _history = [_lastSummary!, ..._history];
        _items = _lastSummary!.missingItems.toList();
        _selectedCategory = 'Todos';
        _query = '';
      });

  void selectCategory(String category) {
    _selectedCategory = category == 'Todos'
        ? category
        : canonicalCategory(category);
    _notify();
  }

  void selectTab(ShoppingTab tab) {
    _selectedTab = tab;
    _notify();
  }

  void setQuery(String value) {
    _query = value;
    _notify();
  }

  Future<bool> togglePurchased(String itemId) =>
      _run(() => _togglePurchasedItem(itemId));
  Future<bool> deleteItem(String itemId) =>
      _run(() => _deleteShoppingItem(itemId));

  Future<bool> purchaseItem(
    String itemId,
    double quantity,
    String unit,
    double price,
  ) => _run(
    () => _updateShoppingItemDetails(
      itemId,
      quantity,
      unit,
      price,
      isPurchased: true,
    ),
  );

  Future<void> reorderItems(
    List<ShoppingItem> sectionItems,
    int oldIndex,
    int newIndex,
  ) async {
    if (isBusy || oldIndex == newIndex) return;
    if (oldIndex < 0 ||
        oldIndex >= sectionItems.length ||
        newIndex < 0 ||
        newIndex >= sectionItems.length) {
      return;
    }

    final reorderedSection = [...sectionItems];
    final movedItem = reorderedSection.removeAt(oldIndex);
    reorderedSection.insert(newIndex, movedItem);

    final sectionIds = sectionItems.map((item) => item.id).toSet();
    final reorderedIds = reorderedSection.map((item) => item.id).toList();
    var reorderedIndex = 0;

    final orderedItemIds = items.map((item) {
      if (!sectionIds.contains(item.id)) return item.id;
      return reorderedIds[reorderedIndex++];
    }).toList();

    await _run(() => _reorderShoppingItems(orderedItemIds));
  }

  Future<void> updateItemDetails(
    String itemId,
    double quantity,
    String unit,
    double actualPrice,
  ) async {
    await _run(
      () => _updateShoppingItemDetails(itemId, quantity, unit, actualPrice),
    );
  }

  List<ShoppingItem> _filterItems(Iterable<ShoppingItem> source) {
    final normalized = query.trim().toLowerCase();
    return source.where((item) {
      final matchesCategory =
          selectedCategory == 'Todos' ||
          canonicalCategory(item.product.category) == selectedCategory;
      final matchesQuery =
          normalized.isEmpty ||
          item.product.name.toLowerCase().contains(normalized);
      return matchesCategory && matchesQuery;
    }).toList();
  }
}
