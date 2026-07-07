class Product {
  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.icon,
    required this.defaultQuantity,
    required this.defaultUnit,
    required this.estimatedPrice,
    this.imageBase64,
  });

  final String id;
  final String name;
  final String category;
  final String icon;
  final double defaultQuantity;
  final String defaultUnit;
  final double estimatedPrice;
  final String? imageBase64;
}
