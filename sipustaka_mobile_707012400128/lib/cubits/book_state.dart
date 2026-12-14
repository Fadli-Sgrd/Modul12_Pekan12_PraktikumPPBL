import '../models/book.dart';

class BookState {
  final List<Book> books;
  final bool isLoading;
  final bool isSyncing;
  final bool isSaving;
  final DateTime? lastSync;
  final String? errorText;
  final String? message;
  final bool isError;

  const BookState({
    this.books = const [],
    this.isLoading = false,
    this.isSyncing = false,
    this.isSaving = false,
    this.lastSync,
    this.errorText,
    this.message,
    this.isError = false,
  });
}
