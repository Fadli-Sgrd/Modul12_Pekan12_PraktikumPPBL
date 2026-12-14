import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/local_db.dart';

// ============================================================
// THEME CUBIT (LIGHT / DARK MODE TERSIMPAN DI SQLITE)
// ============================================================

class ThemeCubit extends Cubit<ThemeMode> {
  final LocalDb db;

  ThemeCubit(this.db, {ThemeMode initialMode = ThemeMode.light})
      : super(initialMode);

  bool get isDark => state == ThemeMode.dark;

  static Future<ThemeMode> loadSavedTheme(LocalDb db) async {
    final value = await db.getSetting('theme_mode');
    return value == 'dark' ? ThemeMode.dark : ThemeMode.light;
  }

  Future<void> toggleTheme() async {
    final next = isDark ? ThemeMode.light : ThemeMode.dark;
    emit(next);
    await db.saveSetting(
      'theme_mode',
      next == ThemeMode.dark ? 'dark' : 'light',
    );
  }
}
