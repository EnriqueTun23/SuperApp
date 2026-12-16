const productCategories = [
  '🥬 Frutas y Verduras',
  '🥩 Carnes',
  '🐟 Pescados',
  '🥛 Lácteos',
  '🍞 Panadería',
  '🍚 Abarrotes',
  '🥫 Enlatados',
  '🧂 Condimentos',
  '🍪 Botanas',
  '🥤 Bebidas',
  '❄️ Congelados',
  '🧹 Limpieza',
  '🧴 Higiene',
  '🧻 Papel',
  '💊 Farmacia',
  '🍼 Bebés',
  '🐶 Mascotas',
  '🍳 Cocina',
  '💡 Hogar',
  '🎉 Temporada',
  '📦 Otros',
];

String canonicalCategory(String category) {
  final value = category.trim().toLowerCase();
  if (value == 'despensa') return '🍚 Abarrotes';
  for (final option in productCategories) {
    if (value == option.toLowerCase() ||
        value == option.substring(option.indexOf(' ') + 1).toLowerCase()) {
      return option;
    }
  }
  return category.trim();
}

String categoryIcon(String category) {
  final value = canonicalCategory(category);
  return productCategories.contains(value) ? value.split(' ').first : '➕';
}
