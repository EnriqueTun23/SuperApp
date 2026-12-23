import '../entities/product.dart';
import '../entities/purchase_summary.dart';
import '../entities/shopping_item.dart';

abstract interface class ShoppingRepository {
  Future<List<Product>> getCatalogProducts();
  Future<List<ShoppingItem>> getShoppingList();
  Future<List<PurchaseSummary>> getHistory();
  Future<void> addItem(
    Product product,
    double quantity,
    String unit,
    String note,
  );
  Future<void> deleteCatalogProduct(String productId);
  Future<void> deleteItem(String itemId);
  Future<void> reorderItems(List<String> itemIds);

  /// Updates details and, when supplied, purchase state in a single operation.
  Future<void> updateItemDetails(
    String itemId,
    double quantity,
    String unit,
    double actualPrice, {
    bool? isPurchased,
  });
  Future<void> togglePurchased(String itemId);

  /// Saves a historical snapshot and removes only purchased items atomically.
  /// Missing items remain in the current list for the next purchase.
  /// An empty list or a failed write leaves both history and the list unchanged.
  Future<PurchaseSummary> savePurchase(
    double total,
    String storeName,
    String notes,
  );
  Future<void> clearCurrentPurchase();
}
