import '../models/laporan.dart';

abstract class LaporanState {
  const LaporanState();
}

class LaporanInitial extends LaporanState {
  const LaporanInitial();
}

class LaporanLoading extends LaporanState {
  const LaporanLoading();
}

class LaporanLoaded extends LaporanState {
  final List<Laporan> laporans;
  final DateTime? lastSync;
  final bool isSyncing;

  const LaporanLoaded(
    this.laporans, {
    this.lastSync,
    this.isSyncing = false,
  });
}

class LaporanError extends LaporanState {
  final String message;

  const LaporanError(this.message);
}
