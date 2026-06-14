import 'package:flutter/material.dart';

class AppColors {
  // Primary
  static const Color turquoise = Color(0xFF2EC4B6);
  static const Color modernBlue = Color(0xFF3A86FF);
  static const Color violet = Color(0xFF6C63FF);

  // Secondary
  static const Color cream = Color(0xFFFFF8E7);
  static const Color background = Color(0xFFF1FAFF);
  static const Color yellow = Color(0xFFFFD166);

  // General
  static const Color surface = Colors.white;
  static const Color textMain = Color(0xFF1E293B);
  static const Color textLight = Color(0xFF64748B);
  
  static const Color success = Color(0xFF5AA703);
  static const Color error = Color(0xFFEF4444);

  // Gradients
  static const Gradient primaryGradient = LinearGradient(
    colors: [turquoise, modernBlue],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const Gradient accentGradient = LinearGradient(
    colors: [violet, modernBlue],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Nunito',
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.light(
        primary: AppColors.turquoise,
        secondary: AppColors.modernBlue,
        tertiary: AppColors.violet,
        background: AppColors.background,
        surface: AppColors.surface,
        error: AppColors.error,
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          color: AppColors.textMain,
          fontWeight: FontWeight.w900,
          fontSize: 34,
        ),
        headlineMedium: TextStyle(
          color: AppColors.textMain,
          fontWeight: FontWeight.w800,
          fontSize: 26,
        ),
        titleLarge: TextStyle(
          color: AppColors.textMain,
          fontWeight: FontWeight.bold,
          fontSize: 22,
        ),
        bodyLarge: TextStyle(
          color: AppColors.textMain,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        bodyMedium: TextStyle(
          color: AppColors.textLight,
          fontSize: 14,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: AppColors.textMain),
        titleTextStyle: TextStyle(
          color: AppColors.textMain,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: AppColors.turquoise,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          textStyle: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
