import 'shopping_item.dart';

class PurchaseSummary {
  const PurchaseSummary({
    required this.id,
    required this.createdAt,
    required this.total,
    required this.foundItems,
    required this.missingItems,
    this.storeName = 'Otro',
    this.notes = '',
  });

  final String id;
  final DateTime createdAt;
  final double total;
  final List<ShoppingItem> foundItems;
  final List<ShoppingItem> missingItems;
  final String storeName;
  final String notes;
}
