import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

class ProductImage extends StatelessWidget {
  const ProductImage({
    required this.icon,
    this.imageBase64,
    this.size = 34,
    super.key,
  });
  final String icon;
  final String? imageBase64;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallback = Text(icon, style: TextStyle(fontSize: size * .75));
    Uint8List? bytes;
    try {
      if (imageBase64 != null) bytes = base64Decode(imageBase64!);
    } on FormatException {
      return fallback;
    }
    if (bytes == null) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.memory(
        bytes,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}
