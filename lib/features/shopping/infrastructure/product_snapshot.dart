import 'dart:convert';

import '../domain/entities/product.dart';

String encodeProduct(Product product) => jsonEncode({
  'id': product.id,
  'name': product.name,
  'category': product.category,
  'icon': product.icon,
  'defaultQuantity': product.defaultQuantity,
  'defaultUnit': product.defaultUnit,
  'estimatedPrice': product.estimatedPrice,
  'imageBase64': product.imageBase64,
});

Product decodeProduct(String value) {
  final data = jsonDecode(value) as Map<String, dynamic>;
  return Product(
    id: data['id'] as String,
    name: data['name'] as String,
    category: data['category'] as String,
    icon: data['icon'] as String,
    defaultQuantity: (data['defaultQuantity'] as num).toDouble(),
    defaultUnit: data['defaultUnit'] as String,
    estimatedPrice: (data['estimatedPrice'] as num).toDouble(),
    imageBase64: data['imageBase64'] as String?,
  );
}
