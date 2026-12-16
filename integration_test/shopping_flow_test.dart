import '../test/support/purchase_flow.dart';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:super_mercado/main.dart';
import 'package:super_mercado/features/shopping/infrastructure/database/app_database.dart';
import 'package:super_mercado/features/shopping/infrastructure/repositories/drift_shopping_repository.dart';

import '../test/support/shopping_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('purchase remains in history after reopening SQLite', (
    tester,
  ) async {
    final directory = await Directory.systemTemp.createTemp(
      'shopping_integration_',
    );
    final file = File('${directory.path}/shopping.sqlite');
    final database = AppDatabase(NativeDatabase(file));
    final repository = DriftShoppingRepository(database);
    final controller = createController(repository);
    var closed = false;
    addTearDown(() async {
      controller.dispose();
      if (!closed) await database.close();
      await directory.delete(recursive: true);
    });
    await waitForController(controller);
    await tester.pumpWidget(SuperMercadoApp(controller: controller));
    await tester.pumpAndSettle();
    await completePurchase(tester);
    expect(controller.items, isEmpty);
    expect(controller.history.single.total, 25);

    await tester.pumpWidget(const SizedBox.shrink());
    await database.close();
    closed = true;
    final reopened = AppDatabase(NativeDatabase(file));
    try {
      final persisted = DriftShoppingRepository(reopened);
      expect(await persisted.getShoppingList(), isEmpty);
      expect(
        (await persisted.getHistory()).single.foundItems.single.quantity,
        1.25,
      );
    } finally {
      await reopened.close();
    }
  });
}
