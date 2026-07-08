import 'package:flutter/material.dart';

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

  List<Product> catalog = [];
  List<ShoppingItem> items = [];
  List<PurchaseSummary> history = [];
  PurchaseSummary? lastSummary;
  ShoppingTab selectedTab = ShoppingTab.list;
  String selectedCategory = 'Todos';
  String query = '';
  bool isLoading = true;

  List<String> get categories {
    final values = catalog.map((product) => product.category).toSet().toList();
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

  Future<void> addProduct(
    Product product,
    double quantity,
    String unit,
    String note,
  ) async {
    await _addShoppingItem(product, quantity, unit, note);
    await refresh();
  }

  Future<void> deleteCatalogProduct(String productId) async {
    await _deleteCatalogProduct(productId);
    await refresh();
  }

  Future<void> clearPurchase() async {
    await _clearCurrentPurchase();
    selectedCategory = 'Todos';
    query = '';
    await refresh();
  }

  Product createManualProduct({
    required String name,
    required String category,
    required double quantity,
    required String unit,
    String note = '',
    String? imageBase64,
  }) {
    return Product(
      id: 'manual-${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      category: category,
      icon: _iconForCategory(category),
      defaultQuantity: quantity,
      defaultUnit: unit,
      estimatedPrice: 0,
      imageBase64: imageBase64,
    );
  }

  Future<void> refresh() async {
    isLoading = true;
    notifyListeners();
    catalog = await _getCatalogProducts();
    items = await _getShoppingList();
    history = await _loadHistory();
    isLoading = false;
    notifyListeners();
  }

  Future<void> saveSummary(double total, String storeName, String notes) async {
    lastSummary = await _savePurchase(total, storeName, notes);
    history = await _loadHistory();
    notifyListeners();
  }

  void selectCategory(String category) {
    selectedCategory = category;
    notifyListeners();
  }

  void selectTab(ShoppingTab tab) {
    selectedTab = tab;
    notifyListeners();
  }

  void setQuery(String value) {
    query = value;
    notifyListeners();
  }

  Future<void> togglePurchased(String itemId) async {
    await _togglePurchasedItem(itemId);
    await refresh();
  }

  Future<void> deleteItem(String itemId) async {
    await _deleteShoppingItem(itemId);
    await refresh();
  }

  Future<void> reorderItems(
    List<ShoppingItem> sectionItems,
    int oldIndex,
    int newIndex,
  ) async {
    if (oldIndex == newIndex) return;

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

    await _reorderShoppingItems(orderedItemIds);
    await refresh();
  }

  Future<void> updateItemDetails(
    String itemId,
    double quantity,
    String unit,
    double actualPrice,
  ) async {
    await _updateShoppingItemDetails(itemId, quantity, unit, actualPrice);
    await refresh();
  }

  List<ShoppingItem> _filterItems(Iterable<ShoppingItem> source) {
    final normalized = query.trim().toLowerCase();
    return source.where((item) {
      final matchesCategory =
          selectedCategory == 'Todos' ||
          item.product.category == selectedCategory;
      final matchesQuery =
          normalized.isEmpty ||
          item.product.name.toLowerCase().contains(normalized);
      return matchesCategory && matchesQuery;
    }).toList();
  }

  String _iconForCategory(String category) {
    return switch (category) {
      '🥬 Frutas y Verduras' || 'Frutas y verduras' => '🥬',
      '🥩 Carnes' => '🥩',
      '🐟 Pescados' => '🐟',
      '🥛 Lácteos' || 'Lacteos' => '🥛',
      '🍞 Panadería' => '🍞',
      '🍚 Abarrotes' || 'Despensa' => '🍚',
      '🥫 Enlatados' => '🥫',
      '🧂 Condimentos' => '🧂',
      '🍪 Botanas' => '🍪',
      '🥤 Bebidas' => '🥤',
      '❄️ Congelados' => '❄️',
      '🧹 Limpieza' || 'Limpieza' => '🧹',
      '🧴 Higiene' => '🧴',
      '🧻 Papel' => '🧻',
      '💊 Farmacia' => '💊',
      '🍼 Bebés' => '🍼',
      '🐶 Mascotas' => '🐶',
      '🍳 Cocina' => '🍳',
      '💡 Hogar' => '💡',
      '🎉 Temporada' => '🎉',
      '📦 Otros' => '📦',
      _ => '➕',
    };
  }

  Future<List<PurchaseSummary>> _loadHistory() async {
    return _getHistory();
  }
}
