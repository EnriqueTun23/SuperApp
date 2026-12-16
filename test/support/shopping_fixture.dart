import 'package:super_mercado/features/shopping/application/shopping_controller.dart';
import 'package:super_mercado/features/shopping/domain/ports/shopping_repository.dart';
import 'package:super_mercado/features/shopping/domain/use_cases/shopping_use_cases.dart';

ShoppingController createController(ShoppingRepository repository) =>
    ShoppingController(
      GetCatalogProducts(repository),
      GetShoppingList(repository),
      GetHistory(repository),
      AddShoppingItem(repository),
      DeleteCatalogProduct(repository),
      TogglePurchasedItem(repository),
      DeleteShoppingItem(repository),
      ReorderShoppingItems(repository),
      UpdateShoppingItemDetails(repository),
      SavePurchase(repository),
      ClearCurrentPurchase(repository),
    );

Future<void> waitForController(ShoppingController controller) async {
  while (controller.isBusy) {
    await Future<void>.delayed(Duration.zero);
  }
}
