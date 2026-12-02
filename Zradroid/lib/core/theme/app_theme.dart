import 'package:flutter/material.dart';

class AppTheme {
  static const navy = Color(0xFF071426);
  static const card = Color(0xFF102440);
  static const cyan = Color(0xFF20C4F4);
  static const blue = Color(0xFF2878E8);
  static const purple = Color(0xFF8657E8);

  static ThemeData dark = ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: navy,
    colorScheme: const ColorScheme.dark(
      primary: cyan,
      secondary: purple,
      surface: card,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: navy,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      color: card,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
    ),
    useMaterial3: true,
  );
}
