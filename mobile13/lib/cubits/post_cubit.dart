import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/post.dart';
import '../models/upload_file.dart';
import '../services/api_service.dart';
import '../services/local_db.dart';
import 'post_state.dart';

// ============================================================
// POST CUBIT (OFFLINE-FIRST: SQLITE + REST API)
// ============================================================

class PostCubit extends Cubit<PostState> {
  final ApiService api;
  final LocalDb db;

  PostCubit(this.api, this.db) : super(const PostState());

  /// 1. Muat cache SQLite terlebih dahulu agar langsung tampil.
  /// 2. Lanjut sinkronisasi dengan API Laravel.
  Future<void> loadPosts() async {
    final cached = await db.getPosts();
    final lastSync = await db.getLastSync();

    if (cached.isNotEmpty) {
      emit(PostState(
        posts: cached,
        lastSync: lastSync,
        isSyncing: true,
      ));
    } else {
      emit(PostState(
        lastSync: lastSync,
        isLoading: true,
      ));
    }

    await syncPosts();
  }

  /// Sinkronisasi ulang daftar artikel dari API ke SQLite.
  Future<void> syncPosts({bool notify = false}) async {
    emit(PostState(
      posts: state.posts,
      isLoading: state.isLoading && state.posts.isEmpty,
      isSyncing: true,
      lastSync: state.lastSync,
    ));

    try {
      final fresh = await api.getPosts();
      await db.replacePosts(fresh);
      final now = DateTime.now();
      await db.saveLastSync(now);

      emit(PostState(
        posts: fresh,
        lastSync: now,
        message: notify ? 'Data tersinkron dengan server 🔄' : null,
      ));
    } on ApiException catch (e) {
      if (state.posts.isNotEmpty) {
        emit(PostState(
          posts: state.posts,
          lastSync: state.lastSync,
          message: notify ? e.message : null,
          isError: notify,
        ));
      } else {
        emit(PostState(
          posts: state.posts,
          lastSync: state.lastSync,
          errorText: e.message,
        ));
      }
    }
  }

  /// Ambil detail satu artikel dari API lalu perbarui cache SQLite.
  Future<void> loadPostDetail(int id) async {
    try {
      final post = await api.getPost(id);
      await db.savePost(post);
      emit(PostState(
        posts: _replacePost(post),
        lastSync: state.lastSync,
      ));
    } on ApiException catch (e) {
      emit(PostState(
        posts: state.posts,
        lastSync: state.lastSync,
        message: e.message,
        isError: true,
      ));
    }
  }

  Future<bool> createPost(
    String title,
    String content, {
    UploadFile? file,
  }) async {
    emit(PostState(
      posts: state.posts,
      lastSync: state.lastSync,
      isSaving: true,
    ));
    try {
      final newPost = await api.createPost(title, content, file: file);
      await db.savePost(newPost);
      final now = DateTime.now();
      await db.saveLastSync(now);

      emit(PostState(
        posts: [newPost, ...state.posts],
        lastSync: now,
        message: 'Post berhasil diterbitkan 🎉',
      ));
      return true;
    } on ApiException catch (e) {
      emit(PostState(
        posts: state.posts,
        lastSync: state.lastSync,
        message: e.message,
        isError: true,
      ));
      return false;
    }
  }

  Future<bool> updatePost(
    int id,
    String title,
    String content, {
    UploadFile? file,
    bool removeFile = false,
  }) async {
    emit(PostState(
      posts: state.posts,
      lastSync: state.lastSync,
      isSaving: true,
    ));
    try {
      final updated = await api.updatePost(
        id,
        title,
        content,
        file: file,
        removeFile: removeFile,
      );
      await db.savePost(updated);
      final now = DateTime.now();
      await db.saveLastSync(now);

      emit(PostState(
        posts: _replacePost(updated),
        lastSync: now,
        message: 'Post berhasil diubah ✏️',
      ));
      return true;
    } on ApiException catch (e) {
      emit(PostState(
        posts: state.posts,
        lastSync: state.lastSync,
        message: e.message,
        isError: true,
      ));
      return false;
    }
  }

  Future<bool> deletePost(int id) async {
    emit(PostState(
      posts: state.posts,
      lastSync: state.lastSync,
      isSaving: true,
    ));
    try {
      await api.deletePost(id);
      await db.deletePost(id);
      final now = DateTime.now();
      await db.saveLastSync(now);

      emit(PostState(
        posts: state.posts.where((p) => p.id != id).toList(),
        lastSync: now,
        message: 'Post berhasil dihapus 🗑️',
      ));
      return true;
    } on ApiException catch (e) {
      emit(PostState(
        posts: state.posts,
        lastSync: state.lastSync,
        message: e.message,
        isError: true,
      ));
      return false;
    }
  }

  List<Post> _replacePost(Post updated) {
    final index = state.posts.indexWhere((p) => p.id == updated.id);
    if (index == -1) return [updated, ...state.posts];
    final copy = [...state.posts];
    copy[index] = updated;
    return copy;
  }
}
