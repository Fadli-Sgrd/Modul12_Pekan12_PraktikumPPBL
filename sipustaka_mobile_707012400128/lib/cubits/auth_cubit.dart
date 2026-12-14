import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/api_service.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  final ApiService api;

  AuthCubit(this.api) : super(const AuthState(isChecking: true));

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
        // Offline / server mati: tetap login memakai sesi SQLite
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
      // Sesi lokal tetap dibersihkan di ApiService
    }
    await api.db.clearLoans();
    emit(const AuthState(message: 'Logout berhasil. Sampai jumpa 👋'));
  }
}
