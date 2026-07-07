import 'package:flutter/widgets.dart';

import 'shopping_controller.dart';

class ShoppingScope extends InheritedNotifier<ShoppingController> {
  const ShoppingScope({
    required ShoppingController controller,
    required super.child,
    super.key,
  }) : super(notifier: controller);

  static ShoppingController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ShoppingScope>();
    assert(scope != null, 'ShoppingScope was not found in the widget tree.');
    return scope!.notifier!;
  }
}
