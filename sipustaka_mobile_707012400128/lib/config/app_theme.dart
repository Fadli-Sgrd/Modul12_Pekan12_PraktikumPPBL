import 'package:flutter/material.dart';

// ============================================================
// WARNA & TEMA APLIKASI SIPUSTAKA (LIGHT & DARK MODE)
// ============================================================

class AppColors {
  static const Color primary = Color(0xFF0984E3); // biru perpustakaan
  static const Color accent = Color(0xFF6C63FF); // biru-ungu
  static const Color background = Color(0xFFF5F7FB);
  static const Color textDark = Color(0xFF1F2340);
  static const Color textGrey = Color(0xFF8A8FA8);
  static const Color success = Color(0xFF00B894);
  static const Color warning = Color(0xFFFDA43C);
  static const Color danger = Color(0xFFFF6B6B);

  // Dark Mode palette
  static const Color darkBackground = Color(0xFF121629);
  static const Color darkCard = Color(0xFF1C213B);
  static const Color darkInput = Color(0xFF252B49);
  static const Color darkText = Color(0xFFF3F5FC);

  static const LinearGradient mainGradient = LinearGradient(
    colors: [primary, accent],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const List<Color> cardColors = [
    Color(0xFF0984E3),
    Color(0xFF6C63FF),
    Color(0xFF00B894),
    Color(0xFFFDA43C),
    Color(0xFFE84393),
    Color(0xFFFF6B6B),
  ];
}

class AppTheme {
  static OutlineInputBorder get _inputBorder => OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      );

  static ThemeData get light {
    return ThemeData(
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: AppColors.background,
      cardColor: Colors.white,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.background,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: _inputBorder,
        enabledBorder: _inputBorder,
        focusedBorder: _inputBorder.copyWith(
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
        errorBorder: _inputBorder.copyWith(
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        focusedErrorBorder: _inputBorder.copyWith(
          borderSide: const BorderSide(color: AppColors.danger, width: 2),
        ),
      ),
    );
  }

  static ThemeData get dark {
    return ThemeData(
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        brightness: Brightness.dark,
      ),
      scaffoldBackgroundColor: AppColors.darkBackground,
      cardColor: AppColors.darkCard,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkInput,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: _inputBorder,
        enabledBorder: _inputBorder,
        focusedBorder: _inputBorder.copyWith(
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
        errorBorder: _inputBorder.copyWith(
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        focusedErrorBorder: _inputBorder.copyWith(
          borderSide: const BorderSide(color: AppColors.danger, width: 2),
        ),
      ),
    );
  }
}
