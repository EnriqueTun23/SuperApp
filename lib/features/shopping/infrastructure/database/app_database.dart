import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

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
  TextColumn get productId => text().references(Products, #id)();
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
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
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
      },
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
