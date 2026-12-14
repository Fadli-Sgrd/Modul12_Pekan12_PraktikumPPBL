import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/laporan.dart';
import '../models/upload_file.dart';
import '../services/api_service.dart';
import '../services/local_db.dart';
import 'laporan_state.dart';

class LaporanCubit extends Cubit<LaporanState> {
  final ApiService _api;
  final LocalDb _db;
  int? _activeKategoriId;

  LaporanCubit(this._api, [LocalDb? db])
      : _db = db ?? _api.db,
        super(const LaporanInitial());

  int? get activeKategoriId => _activeKategoriId;

  List<Laporan> get _currentLaporans {
    final s = state;
    return s is LaporanLoaded ? s.laporans : const [];
  }

  Future<void> loadLaporans({int? kategoriId}) async {
    _activeKategoriId = kategoriId;
    final cached = await _db.getLaporans(kategoriId: kategoriId);
    final lastSync = await _db.getLastSync();

    if (cached.isNotEmpty) {
      emit(LaporanLoaded(cached, lastSync: lastSync, isSyncing: true));
    } else {
      emit(const LaporanLoading());
    }

    await syncLaporans();
  }

  Future<void> syncLaporans() async {
    final cached = _currentLaporans.isNotEmpty
        ? _currentLaporans
        : await _db.getLaporans(kategoriId: _activeKategoriId);
    final lastSync = await _db.getLastSync();

    if (cached.isNotEmpty) {
      emit(LaporanLoaded(cached, lastSync: lastSync, isSyncing: true));
    }

    try {
      final items = await _api.getLaporans(kategoriId: _activeKategoriId);
      if (_activeKategoriId == null) {
        await _db.replaceLaporans(items);
      } else {
        for (final item in items) {
          await _db.saveLaporan(item);
        }
      }
      final now = DateTime.now();
      await _db.saveLastSync(now);
      emit(LaporanLoaded(items, lastSync: now));
    } catch (e) {
      if (cached.isNotEmpty) {
        emit(LaporanLoaded(cached, lastSync: lastSync));
      } else {
        emit(LaporanError(e.toString()));
      }
    }
  }

  Future<String?> createLaporan({
    required String token,
    required int kategoriId,
    required String judul,
    required String lokasi,
    required String deskripsi,
    required int nominal,
    UploadFile? bukti,
  }) async {
    final previous = _currentLaporans;
    final lastSync = await _db.getLastSync();
    emit(LaporanLoaded(previous, lastSync: lastSync, isSyncing: true));
    try {
      final created = await _api.createLaporan(
        token: token,
        kategoriId: kategoriId,
        judul: judul,
        lokasi: lokasi,
        deskripsi: deskripsi,
        nominal: nominal,
        bukti: bukti,
      );
      await _db.saveLaporan(created);
      final items = await _api.getLaporans(kategoriId: _activeKategoriId);
      if (_activeKategoriId == null) {
        await _db.replaceLaporans(items);
      }
      final now = DateTime.now();
      await _db.saveLastSync(now);
      emit(LaporanLoaded(items, lastSync: now));
      return null;
    } catch (e) {
      if (previous.isNotEmpty) {
        emit(LaporanLoaded(previous, lastSync: lastSync));
      } else {
        emit(LaporanError(e.toString()));
      }
      return e.toString();
    }
  }

  Future<String?> updateLaporan({
    required String token,
    required int id,
    required int kategoriId,
    required String judul,
    required String lokasi,
    required String deskripsi,
    required int nominal,
    required String status,
    UploadFile? bukti,
    bool hapusBukti = false,
  }) async {
    final previous = _currentLaporans;
    final lastSync = await _db.getLastSync();
    emit(LaporanLoaded(previous, lastSync: lastSync, isSyncing: true));
    try {
      final updated = await _api.updateLaporan(
        token: token,
        id: id,
        kategoriId: kategoriId,
        judul: judul,
        lokasi: lokasi,
        deskripsi: deskripsi,
        nominal: nominal,
        status: status,
        bukti: bukti,
        hapusBukti: hapusBukti,
      );
      await _db.saveLaporan(updated);
      final items = await _api.getLaporans(kategoriId: _activeKategoriId);
      if (_activeKategoriId == null) {
        await _db.replaceLaporans(items);
      }
      final now = DateTime.now();
      await _db.saveLastSync(now);
      emit(LaporanLoaded(items, lastSync: now));
      return null;
    } catch (e) {
      if (previous.isNotEmpty) {
        emit(LaporanLoaded(previous, lastSync: lastSync));
      } else {
        emit(LaporanError(e.toString()));
      }
      return e.toString();
    }
  }

  Future<String?> deleteLaporan({
    required String token,
    required int id,
  }) async {
    final previous = _currentLaporans;
    final lastSync = await _db.getLastSync();
    emit(LaporanLoaded(previous, lastSync: lastSync, isSyncing: true));
    try {
      await _api.deleteLaporan(token: token, id: id);
      await _db.deleteLaporan(id);
      final items = await _api.getLaporans(kategoriId: _activeKategoriId);
      if (_activeKategoriId == null) {
        await _db.replaceLaporans(items);
      }
      final now = DateTime.now();
      await _db.saveLastSync(now);
      emit(LaporanLoaded(items, lastSync: now));
      return null;
    } catch (e) {
      if (previous.isNotEmpty) {
        emit(LaporanLoaded(previous, lastSync: lastSync));
      } else {
        emit(LaporanError(e.toString()));
      }
      return e.toString();
    }
  }
}
