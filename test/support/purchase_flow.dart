import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> completePurchase(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Agregar producto'));
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Agregar a la lista').first);
  await tester.pumpAndSettle();
  // Let the added-product snackbar leave before interacting with bottom actions.
  await tester.pump(const Duration(seconds: 4));
  await tester.pumpAndSettle();
  await tester.tap(find.byType(Checkbox).first);
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const ValueKey('item-quantity')), '1,25');
  await tester.enterText(find.byKey(const ValueKey('item-price')), '20');
  await tester.tap(find.text('Guardar'));
  await tester.pumpAndSettle();
  for (final label in ['Ir a comprar', 'Finalizar compra', 'Guardar compra']) {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text(label),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }
}
