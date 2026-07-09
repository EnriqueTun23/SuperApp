import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../application/shopping_scope.dart';
import '../../domain/entities/purchase_summary.dart';
import '../molecules/purchase_summary_group.dart';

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
                (summary) => _HistorySummaryCard(summary: summary),
              ),
          ],
        );
      },
    );
  }
}

class _HistorySummaryCard extends StatelessWidget {
  const _HistorySummaryCard({required this.summary});

  final PurchaseSummary summary;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceHigh,
        borderRadius: BorderRadius.circular(8),
      ),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          leading: const Icon(Icons.receipt_long, color: AppTheme.primary),
          title: Text(
            summary.storeName,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          subtitle: Text(
            '${_formatDate(summary.createdAt)} · '
            '${summary.foundItems.length} encontrados · '
            '${summary.missingItems.length} faltantes',
            style: const TextStyle(color: AppTheme.mutedText),
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '\$${summary.total.toStringAsFixed(2)}',
                style: const TextStyle(
                  color: AppTheme.primary,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 2),
              const Icon(Icons.expand_more, color: AppTheme.mutedText),
            ],
          ),
          children: [
            PurchaseSummaryGroup(
              title: 'Articulos que SI hubo',
              color: AppTheme.primary,
              items: summary.foundItems,
              showPrices: true,
            ),
            const SizedBox(height: 12),
            PurchaseSummaryGroup(
              title: 'Articulos que NO hubo',
              color: AppTheme.danger,
              items: summary.missingItems,
            ),
            if (summary.notes.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Notas',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      summary.notes,
                      style: const TextStyle(color: AppTheme.mutedText),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }
}
