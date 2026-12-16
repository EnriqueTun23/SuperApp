import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../seed_products.dart';

part 'app_database.g.dart';

@DataClassName('ProductRow')
class Products extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get category => text()();
  TextColumn get icon => text()();
  RealColumn get defaultQuantity => real()();
  TextColumn get defaultUnit => text()();
  RealColumn get estimatedPrice => real()();
  TextColumn get imageBase64 => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('ShoppingItemRow')
class ShoppingItems extends Table {
  TextColumn get id => text()();
  TextColumn get productId => text().references(Products, #id)();
  RealColumn get quantity => real()();
  TextColumn get unit => text()();
  RealColumn get actualPrice => real().withDefault(const Constant(0))();
  TextColumn get note => text().withDefault(const Constant(''))();
  BoolColumn get isPurchased => boolean().withDefault(const Constant(false))();
  BoolColumn get isNew => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
  IntColumn get position => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('PurchaseSummaryRow')
class PurchaseSummaries extends Table {
  TextColumn get id => text()();
  DateTimeColumn get createdAt => dateTime()();
  RealColumn get total => real()();
  TextColumn get storeName => text().withDefault(const Constant('Otro'))();
  TextColumn get notes => text().withDefault(const Constant(''))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('PurchaseSummaryItemRow')
class PurchaseSummaryItems extends Table {
  TextColumn get id => text()();
  TextColumn get summaryId => text().references(PurchaseSummaries, #id)();
  TextColumn get productId => text()();
  TextColumn get productSnapshot => text()();
  RealColumn get quantity => real()();
  TextColumn get unit => text()();
  RealColumn get actualPrice => real().withDefault(const Constant(0))();
  TextColumn get note => text().withDefault(const Constant(''))();
  BoolColumn get wasPurchased => boolean()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DriftDatabase(
  tables: [Products, ShoppingItems, PurchaseSummaries, PurchaseSummaryItems],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (m) async {
        await m.createAll();
        for (final product in seedProducts) {
          await into(products).insert(
            ProductsCompanion.insert(
              id: product.id,
              name: product.name,
              category: product.category,
              icon: product.icon,
              defaultQuantity: product.defaultQuantity,
              defaultUnit: product.defaultUnit,
              estimatedPrice: product.estimatedPrice,
              createdAt: DateTime.now(),
            ),
          );
        }
      },
      onUpgrade: (m, from, to) async {
        if (from < 2) {
          await m.addColumn(shoppingItems, shoppingItems.actualPrice);
          await m.addColumn(
            purchaseSummaryItems,
            purchaseSummaryItems.actualPrice,
          );
        }
        if (from < 3) {
          await m.addColumn(purchaseSummaries, purchaseSummaries.storeName);
        }
        if (from < 4) {
          await m.addColumn(shoppingItems, shoppingItems.position);
          await customStatement('''
            UPDATE shopping_items SET position = (
              SELECT COUNT(*) FROM shopping_items AS earlier
              WHERE earlier.created_at < shopping_items.created_at
                 OR (earlier.created_at = shopping_items.created_at
                     AND earlier.id < shopping_items.id)
            )
          ''');
          await m.alterTable(
            TableMigration(
              purchaseSummaryItems,
              newColumns: [purchaseSummaryItems.productSnapshot],
              columnTransformer: {
                purchaseSummaryItems.productSnapshot:
                    const CustomExpression<String>('''
                (SELECT json_object(
                  'id', p.id, 'name', p.name, 'category', p.category,
                  'icon', p.icon, 'defaultQuantity', p.default_quantity,
                  'defaultUnit', p.default_unit, 'estimatedPrice', p.estimated_price,
                  'imageBase64', p.image_base64
                ) FROM products p WHERE p.id = purchase_summary_items.product_id)
              '''),
              },
            ),
          );
        }
      },
      beforeOpen: (_) async => customStatement('PRAGMA foreign_keys = ON'),
    );
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final directory = await getApplicationDocumentsDirectory();
    final file = File(p.join(directory.path, 'super_mercado.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
