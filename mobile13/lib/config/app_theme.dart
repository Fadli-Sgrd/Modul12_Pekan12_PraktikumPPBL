import 'package:flutter/material.dart';

// ============================================================
// WARNA & TEMA APLIKASI (LIGHT & DARK MODE)
// ============================================================

class AppColors {
  static const Color primary = Color(0xFF6C63FF); // ungu
  static const Color accent = Color(0xFFB462F5); // ungu-pink
  static const Color background = Color(0xFFF5F6FB); // abu sangat muda
  static const Color textDark = Color(0xFF1F2340);
  static const Color textGrey = Color(0xFF8A8FA8);
  static const Color success = Color(0xFF00B894); // hijau
  static const Color danger = Color(0xFFFF6B6B); // merah

  // Warna khusus Dark Mode
  static const Color darkBackground = Color(0xFF131524);
  static const Color darkCard = Color(0xFF1E2238);
  static const Color darkInput = Color(0xFF272B44);
  static const Color darkText = Color(0xFFF3F4FA);

  // Gradasi warna utama (dipakai di header & tombol)
  static const LinearGradient mainGradient = LinearGradient(
    colors: [primary, accent],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Warna-warni untuk ikon kartu post
  static const List<Color> cardColors = [
    Color(0xFF6C63FF),
    Color(0xFFFF6B6B),
    Color(0xFF00B894),
    Color(0xFFFDA43C),
    Color(0xFF0984E3),
    Color(0xFFE84393),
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
      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: AppColors.textDark),
        bodyMedium: TextStyle(color: AppColors.textDark),
      ),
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
      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: AppColors.darkText),
        bodyMedium: TextStyle(color: AppColors.darkText),
      ),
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
