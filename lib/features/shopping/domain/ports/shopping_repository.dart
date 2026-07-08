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
  Future<void> updateItemDetails(
    String itemId,
    double quantity,
    String unit,
    double actualPrice,
  );
  Future<void> togglePurchased(String itemId);
  Future<PurchaseSummary> savePurchase(
    double total,
    String storeName,
    String notes,
  );
  Future<void> clearCurrentPurchase();
}
