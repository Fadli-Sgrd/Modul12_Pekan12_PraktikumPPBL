import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/api_service.dart';
import 'auth_state.dart';

// ============================================================
// AUTH CUBIT (SESI TERSIMPAN DI SQLITE)
// ============================================================

class AuthCubit extends Cubit<AuthState> {
  final ApiService api;

  AuthCubit(this.api) : super(const AuthState(isChecking: true));

  /// Dipanggil saat aplikasi dibuka atau koneksi kembali online.
  /// Jika server tidak dapat dihubungi, profil user dari SQLite tetap dipertahankan.
  Future<void> checkLogin() async {
    final token = await api.db.getToken();
    final savedUser = await api.db.getSessionUser();
    if (token == null) {
      emit(const AuthState());
      return;
    }

    try {
      final user = await api.getMe();
      emit(AuthState(user: user));
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await api.db.clearSession();
        emit(AuthState(message: e.message, isError: true));
      } else {
        // Sedang offline / server mati: tetap login memakai data SQLite
        emit(AuthState(user: savedUser));
      }
    }
  }

  Future<bool> login(String email, String password) async {
    emit(const AuthState(isLoading: true));
    try {
      final user = await api.login(email, password);
      emit(AuthState(user: user, message: 'Login berhasil. Halo, ${user.name}!'));
      return true;
    } on ApiException catch (e) {
      emit(AuthState(message: e.message, isError: true));
      return false;
    }
  }

  Future<bool> register(String name, String email, String password) async {
    emit(const AuthState(isLoading: true));
    try {
      await api.register(name, email, password);
      emit(const AuthState(message: 'Registrasi berhasil, silakan login 🎉'));
      return true;
    } on ApiException catch (e) {
      emit(AuthState(message: e.message, isError: true));
      return false;
    }
  }

  Future<void> logout() async {
    emit(AuthState(user: state.user, isLoading: true));
    try {
      await api.logout();
    } on ApiException {
      // Sesi di SQLite tetap sudah dibersihkan di ApiService.logout()
    }
    emit(const AuthState(message: 'Logout berhasil. Sampai jumpa 👋'));
  }
}
