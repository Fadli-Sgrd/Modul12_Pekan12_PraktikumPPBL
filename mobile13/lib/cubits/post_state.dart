import '../models/post.dart';

// ============================================================
// STATE POST (API + CACHE SQLITE)
// ============================================================

class PostState {
  final List<Post> posts; // daftar artikel
  final bool isLoading; // sedang memuat awal (saat cache masih kosong)
  final bool isSyncing; // sedang sinkronisasi dengan server di latar
  final bool isSaving; // sedang tambah / ubah / hapus artikel
  final DateTime? lastSync; // waktu sinkronisasi terakhir
  final String? errorText; // error saat gagal & cache kosong
  final String? message; // pesan untuk SnackBar
  final bool isError; // true = pesan error (merah)

  const PostState({
    this.posts = const [],
    this.isLoading = false,
    this.isSyncing = false,
    this.isSaving = false,
    this.lastSync,
    this.errorText,
    this.message,
    this.isError = false,
  });
}
