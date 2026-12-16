import 'package:flutter/material.dart';

import '../../application/shopping_scope.dart';

class ShoppingStatus extends StatelessWidget {
  const ShoppingStatus({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final controller = ShoppingScope.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800),
        child: Column(
          children: [
            if (controller.isBusy) const LinearProgressIndicator(),
            Expanded(
              child: IgnorePointer(ignoring: controller.isBusy, child: child),
            ),
            if (controller.error != null)
              Material(
                color: Theme.of(context).colorScheme.errorContainer,
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Wrap(
                      spacing: 12,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(controller.error!),
                        TextButton(
                          onPressed: controller.isBusy
                              ? null
                              : controller.refresh,
                          child: const Text('Reintentar carga'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
