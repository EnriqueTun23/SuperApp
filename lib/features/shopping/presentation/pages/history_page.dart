import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../application/shopping_scope.dart';

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = ShoppingScope.of(context);

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final summaries = controller.history;

        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Historial',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 18),
            if (summaries.isEmpty)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceHigh,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text('Tus compras guardadas apareceran aqui.'),
              )
            else
              ...summaries.map(
                (summary) => Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceHigh,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.receipt_long, color: AppTheme.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              summary.storeName,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              '${summary.foundItems.length} encontrados · '
                              '${summary.missingItems.length} faltantes',
                              style: const TextStyle(color: AppTheme.mutedText),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '\$${summary.total.toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: AppTheme.primary,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
