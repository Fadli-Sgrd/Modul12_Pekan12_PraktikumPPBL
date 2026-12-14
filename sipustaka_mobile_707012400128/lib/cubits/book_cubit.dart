import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/book.dart';
import '../models/upload_file.dart';
import '../services/api_service.dart';
import '../services/local_db.dart';
import 'book_state.dart';

class BookCubit extends Cubit<BookState> {
  final ApiService api;
  final LocalDb db;

  BookCubit(this.api, this.db) : super(const BookState());

  Future<void> loadBooks() async {
    final cached = await db.getBooks();
    final lastSync = await db.getLastSync();

    if (cached.isNotEmpty) {
      emit(BookState(
        books: cached,
        lastSync: lastSync,
        isSyncing: true,
      ));
    } else {
      emit(BookState(
        lastSync: lastSync,
        isLoading: true,
      ));
    }

    await syncBooks();
  }

  Future<void> syncBooks({bool notify = false}) async {
    emit(BookState(
      books: state.books,
      isLoading: state.isLoading && state.books.isEmpty,
      isSyncing: true,
      lastSync: state.lastSync,
    ));

    try {
      final fresh = await api.getBooks();
      await db.replaceBooks(fresh);
      final now = DateTime.now();
      await db.saveLastSync(now);

      emit(BookState(
        books: fresh,
        lastSync: now,
        message: notify ? 'Katalog buku tersinkron 🔄' : null,
      ));
    } on ApiException catch (e) {
      if (state.books.isNotEmpty) {
        emit(BookState(
          books: state.books,
          lastSync: state.lastSync,
          message: notify ? e.message : null,
          isError: notify,
        ));
      } else {
        emit(BookState(
          books: state.books,
          lastSync: state.lastSync,
          errorText: e.message,
        ));
      }
    }
  }

  Future<void> loadBookDetail(int id) async {
    try {
      final book = await api.getBook(id);
      await db.saveBook(book);
      emit(BookState(
        books: _replaceBook(book),
        lastSync: state.lastSync,
      ));
    } on ApiException catch (e) {
      emit(BookState(
        books: state.books,
        lastSync: state.lastSync,
        message: e.message,
        isError: true,
      ));
    }
  }

  Future<bool> createBook({
    required String judul,
    required String penulis,
    required String penerbit,
    required String tahunTerbit,
    required String stok,
    UploadFile? cover,
  }) async {
    emit(BookState(
      books: state.books,
      lastSync: state.lastSync,
      isSaving: true,
    ));
    try {
      final newBook = await api.createBook(
        judul: judul,
        penulis: penulis,
        penerbit: penerbit,
        tahunTerbit: tahunTerbit,
        stok: stok,
        cover: cover,
      );
      await db.saveBook(newBook);
      final now = DateTime.now();
      await db.saveLastSync(now);

      emit(BookState(
        books: [newBook, ...state.books],
        lastSync: now,
        message: 'Buku berhasil ditambahkan 📚',
      ));
      return true;
    } on ApiException catch (e) {
      emit(BookState(
        books: state.books,
        lastSync: state.lastSync,
        message: e.message,
        isError: true,
      ));
      return false;
    }
  }

  Future<bool> updateBook({
    required int id,
    required String judul,
    required String penulis,
    required String penerbit,
    required String tahunTerbit,
    required String stok,
    UploadFile? cover,
    bool removeCover = false,
  }) async {
    emit(BookState(
      books: state.books,
      lastSync: state.lastSync,
      isSaving: true,
    ));
    try {
      final updated = await api.updateBook(
        id: id,
        judul: judul,
        penulis: penulis,
        penerbit: penerbit,
        tahunTerbit: tahunTerbit,
        stok: stok,
        cover: cover,
        removeCover: removeCover,
      );
      await db.saveBook(updated);
      final now = DateTime.now();
      await db.saveLastSync(now);

      emit(BookState(
        books: _replaceBook(updated),
        lastSync: now,
        message: 'Data buku berhasil diperbarui ✏️',
      ));
      return true;
    } on ApiException catch (e) {
      emit(BookState(
        books: state.books,
        lastSync: state.lastSync,
        message: e.message,
        isError: true,
      ));
      return false;
    }
  }

  Future<bool> deleteBook(int id) async {
    emit(BookState(
      books: state.books,
      lastSync: state.lastSync,
      isSaving: true,
    ));
    try {
      await api.deleteBook(id);
      await db.deleteBook(id);
      final now = DateTime.now();
      await db.saveLastSync(now);

      emit(BookState(
        books: state.books.where((b) => b.id != id).toList(),
        lastSync: now,
        message: 'Buku berhasil dihapus 🗑️',
      ));
      return true;
    } on ApiException catch (e) {
      emit(BookState(
        books: state.books,
        lastSync: state.lastSync,
        message: e.message,
        isError: true,
      ));
      return false;
    }
  }

  List<Book> _replaceBook(Book newBook) {
    final index = state.books.indexWhere((b) => b.id == newBook.id);
    if (index == -1) return [newBook, ...state.books];
    return state.books.map((b) => b.id == newBook.id ? newBook : b).toList();
  }
}
