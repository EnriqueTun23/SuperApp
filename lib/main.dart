import 'dart:async';
import 'features/shopping/presentation/organisms/shopping_status.dart';
import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'features/shopping/application/shopping_controller.dart';
import 'features/shopping/application/shopping_scope.dart';
import 'features/shopping/domain/use_cases/shopping_use_cases.dart';
import 'features/shopping/infrastructure/database/app_database.dart';
import 'features/shopping/infrastructure/repositories/drift_shopping_repository.dart';
import 'features/shopping/presentation/pages/app_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final database = AppDatabase();
  final repository = DriftShoppingRepository(database);
  final controller = ShoppingController(
    GetCatalogProducts(repository),
    GetShoppingList(repository),
    GetHistory(repository),
    AddShoppingItem(repository),
    DeleteCatalogProduct(repository),
    TogglePurchasedItem(repository),
    DeleteShoppingItem(repository),
    ReorderShoppingItems(repository),
    UpdateShoppingItemDetails(repository),
    SavePurchase(repository),
    ClearCurrentPurchase(repository),
  );

  runApp(_OwnedApp(controller: controller, database: database));
}

class SuperMercadoApp extends StatelessWidget {
  const SuperMercadoApp({required this.controller, super.key});

  final ShoppingController controller;

  @override
  Widget build(BuildContext context) {
    return ShoppingScope(
      controller: controller,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Super Mercado',
        theme: AppTheme.dark(),
        builder: (context, child) => ShoppingStatus(child: child!),
        home: const AppShell(),
      ),
    );
  }
}

class _OwnedApp extends StatefulWidget {
  const _OwnedApp({required this.controller, required this.database});
  final ShoppingController controller;
  final AppDatabase database;
  @override
  State<_OwnedApp> createState() => _OwnedAppState();
}

class _OwnedAppState extends State<_OwnedApp> {
  @override
  void dispose() {
    widget.controller.dispose();
    unawaited(widget.database.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      SuperMercadoApp(controller: widget.controller);
}
