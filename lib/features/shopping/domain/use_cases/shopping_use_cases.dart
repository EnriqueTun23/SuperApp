import '../shopping_validation.dart';
import '../entities/product.dart';
import '../entities/purchase_summary.dart';
import '../entities/shopping_item.dart';
import '../ports/shopping_repository.dart';

class GetCatalogProducts {
  const GetCatalogProducts(this._repository);
  final ShoppingRepository _repository;

  Future<List<Product>> call() => _repository.getCatalogProducts();
}

class GetShoppingList {
  const GetShoppingList(this._repository);
  final ShoppingRepository _repository;

  Future<List<ShoppingItem>> call() => _repository.getShoppingList();
}

class GetHistory {
  const GetHistory(this._repository);
  final ShoppingRepository _repository;

  Future<List<PurchaseSummary>> call() => _repository.getHistory();
}

class AddShoppingItem {
  const AddShoppingItem(this._repository);
  final ShoppingRepository _repository;

  Future<void> call(
    Product product,
    double quantity,
    String unit,
    String note,
  ) {
    validateItem(quantity, unit, 0);
    if (product.name.trim().isEmpty) throw ArgumentError('Nombre obligatorio');
    return _repository.addItem(product, quantity, unit, note);
  }
}

class DeleteCatalogProduct {
  const DeleteCatalogProduct(this._repository);
  final ShoppingRepository _repository;

  Future<void> call(String productId) {
    return _repository.deleteCatalogProduct(productId);
  }
}

class TogglePurchasedItem {
  const TogglePurchasedItem(this._repository);
  final ShoppingRepository _repository;

  Future<void> call(String itemId) => _repository.togglePurchased(itemId);
}

class DeleteShoppingItem {
  const DeleteShoppingItem(this._repository);
  final ShoppingRepository _repository;

  Future<void> call(String itemId) => _repository.deleteItem(itemId);
}

class ReorderShoppingItems {
  const ReorderShoppingItems(this._repository);
  final ShoppingRepository _repository;

  Future<void> call(List<String> itemIds) => _repository.reorderItems(itemIds);
}

class UpdateShoppingItemDetails {
  const UpdateShoppingItemDetails(this._repository);
  final ShoppingRepository _repository;

  Future<void> call(
    String itemId,
    double quantity,
    String unit,
    double actualPrice, {
    bool? isPurchased,
  }) {
    validateItem(quantity, unit, actualPrice, purchased: isPurchased == true);
    return _repository.updateItemDetails(
      itemId,
      quantity,
      unit,
      actualPrice,
      isPurchased: isPurchased,
    );
  }
}

class SavePurchase {
  const SavePurchase(this._repository);
  final ShoppingRepository _repository;

  Future<PurchaseSummary> call(double total, String storeName, String notes) {
    validateTotal(total);
    return _repository.savePurchase(total, storeName, notes);
  }
}

class ClearCurrentPurchase {
  const ClearCurrentPurchase(this._repository);
  final ShoppingRepository _repository;

  Future<void> call() => _repository.clearCurrentPurchase();
}
