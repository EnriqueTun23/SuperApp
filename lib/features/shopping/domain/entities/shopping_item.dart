import 'product.dart';

class ShoppingItem {
  const ShoppingItem({
    required this.id,
    required this.product,
    required this.quantity,
    required this.unit,
    this.actualPrice = 0,
    this.note = '',
    this.isPurchased = false,
    this.isNew = false,
  });

  final String id;
  final Product product;
  final double quantity;
  final String unit;
  final double actualPrice;
  final String note;
  final bool isPurchased;
  final bool isNew;

  ShoppingItem copyWith({
    Product? product,
    double? quantity,
    String? unit,
    double? actualPrice,
    String? note,
    bool? isPurchased,
    bool? isNew,
  }) {
    return ShoppingItem(
      id: id,
      product: product ?? this.product,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      actualPrice: actualPrice ?? this.actualPrice,
      note: note ?? this.note,
      isPurchased: isPurchased ?? this.isPurchased,
      isNew: isNew ?? this.isNew,
    );
  }
}
