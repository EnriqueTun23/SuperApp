import 'shopping_item.dart';

class PurchaseSummary {
  PurchaseSummary({
    required this.id,
    required this.createdAt,
    required this.total,
    required List<ShoppingItem> foundItems,
    required List<ShoppingItem> missingItems,
    this.storeName = 'Otro',
    this.notes = '',
  }) : foundItems = List.unmodifiable(foundItems),
       missingItems = List.unmodifiable(missingItems);

  final String id;
  final DateTime createdAt;
  final double total;
  final List<ShoppingItem> foundItems;
  final List<ShoppingItem> missingItems;
  final String storeName;
  final String notes;
}
