import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/kategori.dart';
import '../services/api_service.dart';
import '../services/local_db.dart';
import 'kategori_state.dart';

class KategoriCubit extends Cubit<KategoriState> {
  final ApiService _api;
  final LocalDb _db;

  KategoriCubit(this._api, [LocalDb? db])
      : _db = db ?? _api.db,
        super(const KategoriInitial());

  List<Kategori> get _currentKategoris {
    final s = state;
    return s is KategoriLoaded ? s.kategoris : const [];
  }

  Future<void> loadKategoris() async {
    final cached = await _db.getKategoris();
    final lastSync = await _db.getLastSync();

    if (cached.isNotEmpty) {
      emit(KategoriLoaded(cached, lastSync: lastSync, isSyncing: true));
    } else {
      emit(const KategoriLoading());
    }

    await syncKategoris();
  }

  Future<void> syncKategoris() async {
    final cached = _currentKategoris.isNotEmpty
        ? _currentKategoris
        : await _db.getKategoris();
    final lastSync = await _db.getLastSync();

    if (cached.isNotEmpty) {
      emit(KategoriLoaded(cached, lastSync: lastSync, isSyncing: true));
    }

    try {
      final items = await _api.getKategoris();
      await _db.replaceKategoris(items);
      final now = DateTime.now();
      await _db.saveLastSync(now);
      emit(KategoriLoaded(items, lastSync: now));
    } catch (e) {
      if (cached.isNotEmpty) {
        emit(KategoriLoaded(cached, lastSync: lastSync));
      } else {
        emit(KategoriError(e.toString()));
      }
    }
  }

  Future<String?> createKategori({
    required String token,
    required String namaKategori,
    String? deskripsi,
  }) async {
    final previous = _currentKategoris;
    final lastSync = await _db.getLastSync();
    emit(KategoriLoaded(previous, lastSync: lastSync, isSyncing: true));
    try {
      await _api.createKategori(
        token: token,
        namaKategori: namaKategori,
        deskripsi: deskripsi,
      );
      final items = await _api.getKategoris();
      await _db.replaceKategoris(items);
      final now = DateTime.now();
      await _db.saveLastSync(now);
      emit(KategoriLoaded(items, lastSync: now));
      return null;
    } catch (e) {
      if (previous.isNotEmpty) {
        emit(KategoriLoaded(previous, lastSync: lastSync));
      } else {
        emit(KategoriError(e.toString()));
      }
      return e.toString();
    }
  }

  Future<String?> deleteKategori({
    required String token,
    required int id,
  }) async {
    final previous = _currentKategoris;
    final lastSync = await _db.getLastSync();
    emit(KategoriLoaded(previous, lastSync: lastSync, isSyncing: true));
    try {
      await _api.deleteKategori(token: token, id: id);
      final items = await _api.getKategoris();
      await _db.replaceKategoris(items);
      final now = DateTime.now();
      await _db.saveLastSync(now);
      emit(KategoriLoaded(items, lastSync: now));
      return null;
    } catch (e) {
      if (previous.isNotEmpty) {
        emit(KategoriLoaded(previous, lastSync: lastSync));
      } else {
        emit(KategoriError(e.toString()));
      }
      return e.toString();
    }
  }

  Future<String?> updateKategori({
    required String token,
    required int id,
    required String namaKategori,
    String? deskripsi,
  }) async {
    final previous = _currentKategoris;
    final lastSync = await _db.getLastSync();
    emit(KategoriLoaded(previous, lastSync: lastSync, isSyncing: true));
    try {
      await _api.updateKategori(
        token: token,
        id: id,
        namaKategori: namaKategori,
        deskripsi: deskripsi,
      );
      final items = await _api.getKategoris();
      await _db.replaceKategoris(items);
      final now = DateTime.now();
      await _db.saveLastSync(now);
      emit(KategoriLoaded(items, lastSync: now));
      return null;
    } catch (e) {
      if (previous.isNotEmpty) {
        emit(KategoriLoaded(previous, lastSync: lastSync));
      } else {
        emit(KategoriError(e.toString()));
      }
      return e.toString();
    }
  }
}
