import 'package:flutter/material.dart';

class AppTheme {
  static const Color background = Color(0xFF071117);
  static const Color surface = Color(0xFF111D25);
  static const Color surfaceHigh = Color(0xFF17252F);
  static const Color border = Color(0xFF263844);
  static const Color primary = Color(0xFF65D34E);
  static const Color danger = Color(0xFFFF5B57);
  static const Color mutedText = Color(0xFF8FA0AA);

  static ThemeData dark() {
    const colorScheme = ColorScheme.dark(
      primary: primary,
      surface: surface,
      error: danger,
      onPrimary: Color(0xFF061008),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      fontFamily: 'Roboto',
      textTheme: const TextTheme(
        headlineMedium: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
        titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        bodyMedium: TextStyle(fontSize: 14),
        labelLarge: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
      ).apply(bodyColor: Colors.white, displayColor: Colors.white),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceHigh,
        hintStyle: const TextStyle(color: mutedText),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
