import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:super_mercado/features/shopping/infrastructure/database/app_database.dart';
import 'package:super_mercado/features/shopping/infrastructure/repositories/drift_shopping_repository.dart';

void main() {
  for (final version in [1, 2, 3]) {
    test(
      'migrate version $version to 4 without losing history or order',
      () async {
        final db = AppDatabase(
          NativeDatabase.memory(
            setup: (raw) {
              final price = version >= 2
                  ? ', actual_price REAL NOT NULL DEFAULT 0'
                  : '';
              final store = version >= 3
                  ? ", store_name TEXT NOT NULL DEFAULT 'Otro'"
                  : '';
              raw.execute('''
          CREATE TABLE products (id TEXT PRIMARY KEY NOT NULL, name TEXT NOT NULL,
            category TEXT NOT NULL, icon TEXT NOT NULL, default_quantity REAL NOT NULL,
            default_unit TEXT NOT NULL, estimated_price REAL NOT NULL,
            image_base64 TEXT, created_at INTEGER NOT NULL);
          CREATE TABLE shopping_items (id TEXT PRIMARY KEY NOT NULL,
            product_id TEXT NOT NULL REFERENCES products(id), quantity REAL NOT NULL,
            unit TEXT NOT NULL, note TEXT NOT NULL DEFAULT '', is_purchased INTEGER NOT NULL DEFAULT 0,
            is_new INTEGER NOT NULL DEFAULT 0, created_at INTEGER NOT NULL $price);
          CREATE TABLE purchase_summaries (id TEXT PRIMARY KEY NOT NULL,
            created_at INTEGER NOT NULL, total REAL NOT NULL, notes TEXT NOT NULL DEFAULT '' $store);
          CREATE TABLE purchase_summary_items (id TEXT PRIMARY KEY NOT NULL,
            summary_id TEXT NOT NULL REFERENCES purchase_summaries(id),
            product_id TEXT NOT NULL REFERENCES products(id), quantity REAL NOT NULL,
            unit TEXT NOT NULL, note TEXT NOT NULL DEFAULT '', was_purchased INTEGER NOT NULL $price);
          INSERT INTO products VALUES ('p', 'Original', 'Despensa', '+', 1, 'pza', 10, NULL, 1);
          INSERT INTO shopping_items (id, product_id, quantity, unit, created_at)
            VALUES ('b', 'p', 1, 'pza', 1), ('a', 'p', 2, 'pza', 1);
          INSERT INTO purchase_summaries (id, created_at, total, notes) VALUES ('s', 1, 10, 'nota');
          INSERT INTO purchase_summary_items (id, summary_id, product_id, quantity, unit, was_purchased)
            VALUES ('si', 's', 'p', 1, 'pza', 1);
          PRAGMA user_version = $version;
        ''');
            },
          ),
        );
        addTearDown(db.close);
        final repository = DriftShoppingRepository(db);
        expect((await repository.getShoppingList()).map((item) => item.id), [
          'a',
          'b',
        ]);
        await repository.deleteCatalogProduct('p');
        final summary = (await repository.getHistory()).single;
        expect(summary.foundItems.single.product.name, 'Original');
        expect(summary.notes, 'nota');
        expect(summary.total, 10);
        expect(
          await db.customSelect('PRAGMA foreign_key_check').get(),
          isEmpty,
        );
        expect(
          (await db.customSelect('PRAGMA user_version').getSingle()).read<int>(
            'user_version',
          ),
          4,
        );
      },
    );
  }
}
