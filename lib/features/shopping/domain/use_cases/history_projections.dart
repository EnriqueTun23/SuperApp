import '../entities/purchase_summary.dart';

class StoreHistory {
  StoreHistory(this.name, List<PurchaseSummary> purchases)
    : purchases = List.unmodifiable(purchases);

  final String name;
  final List<PurchaseSummary> purchases;
}

class PriceObservation {
  const PriceObservation({required this.price, required this.date});

  final double price;
  final DateTime date;
}

class StorePriceHistory {
  StorePriceHistory(this.name, List<PriceObservation> observations)
    : observations = List.unmodifiable(observations);

  final String name;
  final List<PriceObservation> observations;

  PriceObservation get latest => observations.first;
}

class ProductPriceHistory {
  ProductPriceHistory(this.name, this.unit, List<StorePriceHistory> stores)
    : stores = List.unmodifiable(stores);

  final String name;
  final String unit;
  final List<StorePriceHistory> stores;
}

String _normalized(String value) =>
    value.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

List<StoreHistory> groupHistoryByStore(List<PurchaseSummary> history) {
  final groups = <String, List<PurchaseSummary>>{};
  final names = <String, String>{};
  final purchases = [...history]
    ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  for (final purchase in purchases) {
    final name = purchase.storeName.trim().isEmpty
        ? 'Otro'
        : purchase.storeName.trim();
    final key = _normalized(name);
    names[key] = name;
    groups.putIfAbsent(key, () => []).add(purchase);
  }
  final result = [
    for (final entry in groups.entries)
      StoreHistory(
        names[entry.key]!,
        entry.value..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
      ),
  ];
  result.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  return result;
}

List<ProductPriceHistory> groupHistoryByProduct(List<PurchaseSummary> history) {
  final products = <(String, String), Map<String, List<PriceObservation>>>{};
  final productNames = <(String, String), (String, String)>{};
  final storeNames = <String, String>{};
  final purchases = [...history]
    ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  for (final purchase in purchases) {
    final storeName = purchase.storeName.trim().isEmpty
        ? 'Otro'
        : purchase.storeName.trim();
    final storeKey = _normalized(storeName);
    storeNames[storeKey] = storeName;
    for (final item in purchase.foundItems) {
      if (!item.actualPrice.isFinite || item.actualPrice <= 0) continue;
      final name = item.product.name.trim();
      final unit = item.unit.trim();
      if (name.isEmpty || unit.isEmpty) continue;
      final key = (_normalized(name), _normalized(unit));
      productNames[key] = (name, unit);
      products
          .putIfAbsent(key, () => {})
          .putIfAbsent(storeKey, () => [])
          .add(
            PriceObservation(price: item.actualPrice, date: purchase.createdAt),
          );
    }
  }

  final result = <ProductPriceHistory>[];
  for (final product in products.entries) {
    final stores = <StorePriceHistory>[
      for (final store in product.value.entries)
        StorePriceHistory(
          storeNames[store.key]!,
          store.value..sort((a, b) => b.date.compareTo(a.date)),
        ),
    ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    final label = productNames[product.key]!;
    result.add(ProductPriceHistory(label.$1, label.$2, stores));
  }
  result.sort((a, b) {
    final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
    return byName != 0 ? byName : a.unit.compareTo(b.unit);
  });
  return result;
}
