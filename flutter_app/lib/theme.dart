import 'package:flutter/material.dart';

class AppColors {
  static const deep = Color(0xFF0B3D2E);
  static const deep2 = Color(0xFF0F5A40);
  static const leaf = Color(0xFF1F8A4C);
  static const lime = Color(0xFF9BD35A);
  static const heat = Color(0xFFF26B1D);
  static const drop = Color(0xFF1798D1);
  static const bg = Color(0xFFEFF5EC);
  static const card = Color(0xFFFFFFFF);
  static const ink = Color(0xFF15302A);
  static const mut = Color(0xFF5B7268);
  static const line = Color(0xFFDFE9E2);
  static const soft = Color(0xFFE7F3E9);
  static const statusBg = Color(0xFFFFF4D8);
  static const dangerBg = Color(0xFFFDE8E3);
  static const dangerInk = Color(0xFFA8341A);
  static const metricBg = Color(0xFFF0F8F4);
  static const metricInk = Color(0xFF096B52);
  static const totalBg = Color(0xFFE4F6EB);
  static const totalInk = Color(0xFF075E45);
}

ThemeData buildAppTheme() {
  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.leaf,
      primary: AppColors.leaf,
      secondary: AppColors.deep2,
      surface: AppColors.card,
    ),
    textTheme: const TextTheme(
      headlineSmall: TextStyle(
        fontWeight: FontWeight.w800,
        color: AppColors.ink,
        letterSpacing: -0.2,
      ),
      titleLarge: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: AppColors.ink,
        height: 1.2,
      ),
      titleMedium: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: AppColors.ink,
      ),
      bodyMedium: TextStyle(
        fontSize: 14.5,
        color: AppColors.ink,
        height: 1.45,
      ),
      bodySmall: TextStyle(
        fontSize: 13,
        color: AppColors.mut,
        height: 1.45,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.leaf,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFC9DCD3)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFC9DCD3)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.leaf, width: 1.8),
      ),
    ),
  );
}
