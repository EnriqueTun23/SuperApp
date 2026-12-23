import '../../../support/purchase_flow.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:super_mercado/core/theme/app_theme.dart';
import 'package:super_mercado/main.dart';
import 'package:super_mercado/features/shopping/application/shopping_scope.dart';
import 'package:super_mercado/features/shopping/domain/entities/product.dart';
import 'package:super_mercado/features/shopping/domain/entities/shopping_item.dart';
import 'package:super_mercado/features/shopping/infrastructure/repositories/in_memory_shopping_repository.dart';
import 'package:super_mercado/features/shopping/presentation/atoms/product_image.dart';
import 'package:super_mercado/features/shopping/presentation/molecules/product_tile.dart';
import 'package:super_mercado/features/shopping/presentation/molecules/product_suggestion_tile.dart';
import 'package:super_mercado/features/shopping/presentation/molecules/purchase_summary_group.dart';
import 'package:super_mercado/features/shopping/presentation/molecules/shopping_item_details_dialog.dart';
import 'package:super_mercado/features/shopping/presentation/organisms/list_section.dart';
import 'package:super_mercado/features/shopping/presentation/pages/add_product_page.dart';
import 'package:super_mercado/features/shopping/presentation/pages/app_shell.dart';
import 'package:super_mercado/features/shopping/presentation/pages/summary_page.dart';

import '../../../support/shopping_fixture.dart';

const product = Product(
  id: 'test',
  name: 'Producto de nombre muy largo para probar la adaptación',
  category: 'Frutas y verduras',
  icon: '+',
  defaultQuantity: 1,
  defaultUnit: 'kg',
  estimatedPrice: 0,
  imageBase64: 'invalid base64!',
);
const item = ShoppingItem(
  id: 'item',
  product: product,
  quantity: 1.25,
  unit: 'kg',
  actualPrice: 1234.50,
  isPurchased: true,
  isNew: true,
);

void main() {
  testWidgets('complete purchase through navigation and forms', (tester) async {
    final controller = createController(InMemoryShoppingRepository());
    addTearDown(controller.dispose);
    await tester.pumpWidget(SuperMercadoApp(controller: controller));
    await tester.pumpAndSettle();
    await completePurchase(tester);
    expect(controller.items, isEmpty);
    expect(controller.history.single.total, 25);
    expect(controller.history.single.foundItems.single.quantity, 1.25);
    expect(tester.takeException(), isNull);
  });

  testWidgets('missing products stay in Mi Lista after saving a purchase', (
    tester,
  ) async {
    final repository = InMemoryShoppingRepository();
    final catalog = await repository.getCatalogProducts();
    await repository.addItem(catalog.first, 1, 'pza', '');
    await repository.addItem(catalog.last, 2, 'pza', 'pendiente');
    final items = await repository.getShoppingList();
    await repository.updateItemDetails(
      items.first.id,
      1,
      'pza',
      20,
      isPurchased: true,
    );
    final controller = createController(repository);
    addTearDown(controller.dispose);
    await tester.pumpWidget(SuperMercadoApp(controller: controller));
    await tester.pumpAndSettle();

    for (final label in ['Ir a comprar', 'Finalizar compra']) {
      await tester.scrollUntilVisible(
        find.text(label),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }
    await tester.scrollUntilVisible(
      find.text('Articulos que NO hubo (1)'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    final missingGroup = find.byWidgetPredicate(
      (widget) =>
          widget is PurchaseSummaryGroup &&
          widget.title == 'Articulos que NO hubo',
    );
    expect(
      find.descendant(of: missingGroup, matching: find.text(catalog.last.name)),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('Guardar compra'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Guardar compra'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 1200));
    await tester.pumpAndSettle();

    expect(find.text('Mi Lista'), findsOneWidget);
    expect(find.byType(ProductTile), findsOneWidget);
    final tile = tester.widget<ProductTile>(find.byType(ProductTile));
    expect(tile.item.id, items.last.id);
    expect(tile.item.isPurchased, isFalse);
    expect(
      controller.history.single.missingItems.single.product.id,
      catalog.last.id,
    );
    expect(
      controller.history.single.foundItems.single.product.id,
      catalog.first.id,
    );
    expect(tester.takeException(), isNull);
  });

  for (final size in [
    const Size(320, 640),
    const Size(600, 800),
    const Size(1024, 768),
    const Size(640, 320),
  ]) {
    testWidgets('cards and manual form adapt to $size at 200% text', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      Widget host(Widget child) => MaterialApp(
        theme: AppTheme.dark(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(2)),
          child: child!,
        ),
        home: Scaffold(body: SingleChildScrollView(child: child)),
      );
      for (final card in <Widget>[
        ProductTile(item: item, showPrice: true, onToggle: () {}),
        ProductSuggestionTile(product: product, onAdd: () {}, onDelete: () {}),
        const PurchaseSummaryGroup(
          title: 'Artículos que sí hubo',
          color: Colors.green,
          items: [item],
          showPrices: true,
        ),
      ]) {
        await tester.pumpWidget(host(card));
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: card.runtimeType.toString(),
        );
      }
      final controller = createController(InMemoryShoppingRepository());
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        ShoppingScope(
          controller: controller,
          child: MaterialApp(
            theme: AppTheme.dark(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(2)),
              child: child!,
            ),
            home: const AddProductPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Manual'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await controller.addProduct(product, 1.25, 'kg', '');
      for (final page in [const AppShell(), const SummaryPage()]) {
        await tester.pumpWidget(
          ShoppingScope(
            controller: controller,
            child: MaterialApp(
              theme: AppTheme.dark(),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(2),
                  viewInsets: const EdgeInsets.only(bottom: 120),
                ),
                child: child!,
              ),
              home: page,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: page.runtimeType.toString(),
        );
      }
    });
  }

  testWidgets('invalid image has a fallback', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ProductImage(icon: '+', imageBase64: 'broken!'),
      ),
    );
    expect(find.text('+'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('details retain fractional precision and reject invalid price', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showShoppingItemDetailsDialog(
              context,
              item: item,
              requirePrice: true,
            ),
            child: const Text('Editar'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Editar'));
    await tester.pumpAndSettle();
    expect(find.text('1.25'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'Infinity');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Agrega el precio'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('summary validates input and saves only once', (tester) async {
    final repository = InMemoryShoppingRepository();
    await repository.addItem(product, 1, 'kg', '');
    final controller = createController(repository);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      ShoppingScope(
        controller: controller,
        child: MaterialApp(home: const SummaryPage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'incorrecto');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Guardar compra'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar compra'));
    await tester.pumpAndSettle();
    expect(controller.history, isEmpty);
    await tester.drag(find.byType(ListView), const Offset(0, 1200));
    await tester.pumpAndSettle();
    expect(find.text('Ingresa un total válido'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, 1200));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '25,50');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Guardar compra'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar compra'));
    await tester.pumpAndSettle();
    expect(controller.history.single.total, 25.50);
    expect(controller.pendingItems.single.product.id, product.id);
    expect(
      controller.history.single.missingItems.single.product.id,
      product.id,
    );
  });

  testWidgets('slow dismissal never leaves a dismissed tile in the tree', (
    tester,
  ) async {
    final gate = Completer<void>();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CustomScrollView(
            slivers: [
              ListSection(
                title: 'Lista',
                items: const [item],
                onToggle: (_) {},
                onDelete: (_) => gate.future,
                onReorder: (_, _) {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.drag(find.byType(Dismissible), const Offset(-600, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quitar').last);
    await tester.pumpAndSettle();
    expect(find.byType(ProductTile), findsOneWidget);
    gate.complete();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('initial loading failure shows retry', (tester) async {
    final controller = createController(_FailedRepository());
    addTearDown(controller.dispose);
    await tester.pumpWidget(SuperMercadoApp(controller: controller));
    await tester.pumpAndSettle();
    expect(find.text('Reintentar carga'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });
}

class _FailedRepository extends InMemoryShoppingRepository {
  @override
  Future<List<Product>> getCatalogProducts() async =>
      throw StateError('offline');
}
