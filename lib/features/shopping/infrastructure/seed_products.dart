import '../domain/entities/product.dart';

const seedProducts = [
  Product(
    id: 'leche',
    name: 'Leche',
    category: '🥛 Lácteos',
    icon: '🥛',
    defaultQuantity: 1,
    defaultUnit: 'pza',
    estimatedPrice: 26,
  ),
  Product(
    id: 'huevos',
    name: 'Huevos',
    category: '🥛 Lácteos',
    icon: '🥚',
    defaultQuantity: 1,
    defaultUnit: 'docena',
    estimatedPrice: 38,
  ),
  Product(
    id: 'pan',
    name: 'Pan de caja',
    category: '🍚 Abarrotes',
    icon: '🍞',
    defaultQuantity: 1,
    defaultUnit: 'pza',
    estimatedPrice: 28.50,
  ),
];
