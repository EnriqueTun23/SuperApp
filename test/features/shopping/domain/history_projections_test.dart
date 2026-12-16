import 'package:flutter_test/flutter_test.dart';
import 'package:super_mercado/features/shopping/domain/entities/product.dart';
import 'package:super_mercado/features/shopping/domain/entities/purchase_summary.dart';
import 'package:super_mercado/features/shopping/domain/entities/shopping_item.dart';
import 'package:super_mercado/features/shopping/domain/use_cases/history_projections.dart';

const milk = Product(
  id: 'milk',
  name: 'Leche',
  category: 'Lácteos',
  icon: '🥛',
  defaultQuantity: 1,
  defaultUnit: 'litro',
  estimatedPrice: 0,
);

ShoppingItem item(
  String id,
  double price, {
  String unit = 'litro',
  bool found = true,
}) => ShoppingItem(
  id: id,
  product: milk,
  quantity: 2,
  unit: unit,
  actualPrice: price,
  isPurchased: found,
);

PurchaseSummary purchase(
  String id,
  int day,
  String store,
  List<ShoppingItem> found, {
  List<ShoppingItem> missing = const [],
}) => PurchaseSummary(
  id: id,
  createdAt: DateTime(2026, 1, day),
  total: 100,
  foundItems: found,
  missingItems: missing,
  storeName: store,
);

void main() {
  test('groups purchases by store and keeps newest purchase first', () {
    final history = [
      purchase('old', 1, 'Neto', [item('a', 20)]),
      purchase('other', 2, 'Walmart', [item('b', 22)]),
      purchase('new', 3, ' neto ', [item('c', 21)]),
    ];

    final stores = groupHistoryByStore(history);
    expect(stores.map((store) => store.name), ['neto', 'Walmart']);
    expect(stores.first.purchases.map((purchase) => purchase.id), [
      'new',
      'old',
    ]);
  });

  test('compares latest unit prices by store and retains older prices', () {
    final history = [
      purchase('old', 1, 'Neto', [item('a', 20)]),
      purchase('other', 2, 'Walmart', [item('b', 22)]),
      purchase('new', 3, 'Neto', [item('c', 21)]),
      purchase('different-unit', 4, 'Neto', [item('d', 10, unit: 'pieza')]),
      purchase(
        'missing',
        5,
        'Walmart',
        [],
        missing: [item('e', 5, found: false)],
      ),
    ];

    final products = groupHistoryByProduct(history);
    expect(products, hasLength(2));
    final liters = products.singleWhere((product) => product.unit == 'litro');
    expect(liters.stores.map((store) => store.name), ['Neto', 'Walmart']);
    expect(liters.stores.first.latest.price, 21);
    expect(liters.stores.first.observations.map((record) => record.price), [
      21,
      20,
    ]);
    expect(liters.stores.last.latest.price, 22);
    expect(
      products
          .singleWhere((product) => product.unit == 'pieza')
          .stores
          .single
          .latest
          .price,
      10,
    );
  });
}
