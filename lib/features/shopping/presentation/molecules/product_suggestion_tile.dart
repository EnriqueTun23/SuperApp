import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/product.dart';

class ProductSuggestionTile extends StatelessWidget {
  const ProductSuggestionTile({
    required this.product,
    required this.onAdd,
    this.onDelete,
    super.key,
  });

  final Product product;
  final VoidCallback onAdd;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 62,
      decoration: BoxDecoration(
        color: AppTheme.surfaceHigh,
        borderRadius: BorderRadius.circular(8),
      ),
      child: ListTile(
        leading: product.imageBase64 == null
            ? Text(product.icon, style: const TextStyle(fontSize: 26))
            : ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.memory(
                  base64Decode(product.imageBase64!),
                  width: 34,
                  height: 34,
                  fit: BoxFit.cover,
                ),
              ),
        title: Text(
          product.name,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(product.category),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (onDelete != null)
              IconButton(
                tooltip: 'Eliminar definitivamente',
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline),
                color: AppTheme.mutedText,
              ),
            IconButton.filled(
              tooltip: 'Agregar a la lista',
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              style: IconButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: const Color(0xFF061008),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
