import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/api_service.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  final ApiService _api;

  AuthCubit(this._api) : super(const AuthInitial());

  String? get currentToken {
    final s = state;
    return s is AuthAuthenticated ? s.token : null;
  }

  Future<void> checkSession() async {
    emit(const AuthLoading());
    final token = await _api.db.getToken();
    final savedUser = await _api.db.getSessionUser();
    if (token == null || token.isEmpty) {
      emit(const AuthUnauthenticated());
      return;
    }

    try {
      final user = await _api.me(token);
      emit(AuthAuthenticated(user: user, token: token));
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await _api.db.clearSession();
        emit(AuthUnauthenticated(message: e.message));
      } else if (savedUser != null) {
        emit(AuthAuthenticated(user: savedUser, token: token));
      } else {
        emit(const AuthUnauthenticated());
      }
    } catch (_) {
      if (savedUser != null) {
        emit(AuthAuthenticated(user: savedUser, token: token));
      } else {
        emit(const AuthUnauthenticated());
      }
    }
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    emit(const AuthLoading());
    try {
      final res = await _api.login(email: email, password: password);
      emit(AuthAuthenticated(user: res.user, token: res.token));
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    emit(const AuthLoading());
    try {
      final res = await _api.register(
        name: name,
        email: email,
        password: password,
        passwordConfirmation: passwordConfirmation,
      );
      emit(AuthAuthenticated(user: res.user, token: res.token));
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> logout() async {
    final token = currentToken ?? await _api.db.getToken();
    emit(const AuthLoading());
    try {
      if (token != null && token.isNotEmpty) {
        await _api.logout(token);
      } else {
        await _api.db.clearSession();
      }
    } catch (_) {
      await _api.db.clearSession();
    } finally {
      emit(const AuthUnauthenticated(message: 'Berhasil logout.'));
    }
  }
}
