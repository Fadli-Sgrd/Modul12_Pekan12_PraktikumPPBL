import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ConnectivityCubit extends Cubit<bool> {
  final Connectivity _connectivity;
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  ConnectivityCubit({
    Connectivity? connectivity,
    bool initialOnline = true,
    bool listenPlugin = true,
  })  : _connectivity = connectivity ?? Connectivity(),
        super(initialOnline) {
    if (listenPlugin) {
      checkNow();
      _subscription = _connectivity.onConnectivityChanged.listen((results) {
        final online = _hasConnection(results);
        if (online != state) emit(online);
      });
    }
  }

  bool _hasConnection(List<ConnectivityResult> results) {
    return results.any((result) => result != ConnectivityResult.none);
  }

  Future<void> checkNow() async {
    try {
      final results = await _connectivity.checkConnectivity();
      final online = _hasConnection(results);
      if (online != state) emit(online);
    } catch (_) {
      // Abaikan saat unit test tanpa plugin
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
