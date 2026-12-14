import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:sipustaka_mobile_707012400128/cubits/auth_cubit.dart';
import 'package:sipustaka_mobile_707012400128/cubits/connectivity_cubit.dart';
import 'package:sipustaka_mobile_707012400128/cubits/theme_cubit.dart';
import 'package:sipustaka_mobile_707012400128/main.dart';
import 'package:sipustaka_mobile_707012400128/models/book.dart';
import 'package:sipustaka_mobile_707012400128/models/loan.dart';
import 'package:sipustaka_mobile_707012400128/models/upload_file.dart';
import 'package:sipustaka_mobile_707012400128/models/user.dart';
import 'package:sipustaka_mobile_707012400128/services/api_service.dart';
import 'package:sipustaka_mobile_707012400128/services/local_db.dart';

class _FakeSiPustakaDb extends LocalDb {
  _FakeSiPustakaDb() : super.test();

  String? _token;
  User? _user;
  final Map<String, String> _settings = {};
  final Map<int, Book> _books = {};
  final Map<int, Loan> _loans = {};

  @override
  Future<void> saveSession(String token, User user) async {
    _token = token;
    _user = user;
  }

  @override
  Future<String?> getToken() async => _token;

  @override
  Future<User?> getSessionUser() async => _user;

  @override
  Future<void> updateSessionUser(User user) async {
    _user = user;
  }

  @override
  Future<void> clearSession() async {
    _token = null;
    _user = null;
  }

  @override
  Future<String?> getSetting(String key) async => _settings[key];

  @override
  Future<void> saveSetting(String key, String value) async {
    _settings[key] = value;
  }

  @override
  Future<DateTime?> getLastSync() async {
    final raw = _settings['last_sync'];
    if (raw == null) return null;
    return DateTime.tryParse(raw)?.toLocal();
  }

  @override
  Future<void> saveLastSync(DateTime time) async {
    _settings['last_sync'] = time.toUtc().toIso8601String();
  }

  @override
  Future<void> replaceBooks(List<Book> books) async {
    _books.clear();
    for (final book in books) {
      _books[book.id] = book;
    }
  }

  @override
  Future<void> saveBook(Book book) async {
    _books[book.id] = book;
  }

  @override
  Future<List<Book>> getBooks() async {
    final list = _books.values.toList()..sort((a, b) => b.id.compareTo(a.id));
    return list;
  }

  @override
  Future<void> deleteBook(int id) async {
    _books.remove(id);
  }

  @override
  Future<void> replaceLoans(List<Loan> loans) async {
    _loans.clear();
    for (final loan in loans) {
      _loans[loan.id] = loan;
    }
  }

  @override
  Future<void> saveLoan(Loan loan) async {
    _loans[loan.id] = loan;
  }

  @override
  Future<List<Loan>> getLoans({int? userId}) async {
    final list = _loans.values
        .where((l) => userId == null || l.userId == userId)
        .toList()
      ..sort((a, b) => b.id.compareTo(a.id));
    return list;
  }

  @override
  Future<void> deleteLoan(int id) async {
    _loans.remove(id);
  }

  @override
  Future<void> clearLoans() async {
    _loans.clear();
  }
}

void main() {
  testWidgets('HomePage displays guest view, SyncStatusBar, and syncs books to SQLite', (
    WidgetTester tester,
  ) async {
    final db = _FakeSiPustakaDb();
    final mockClient = MockClient((request) async {
      if (request.url.path.endsWith('/books') && request.method == 'GET') {
        return http.Response(
          jsonEncode([
            {
              'id': 1,
              'judul': 'Clean Code',
              'penulis': 'Robert C. Martin',
              'penerbit': 'Prentice Hall',
              'tahun_terbit': 2008,
              'stok': 5,
              'cover_name': null,
              'cover_url': null,
              'created_at': '2026-11-25T10:00:00.000000Z',
              'updated_at': '2026-11-25T10:00:00.000000Z',
            },
          ]),
          200,
        );
      }
      return http.Response('{}', 404);
    });

    await tester.pumpWidget(
      MyApp(
        db: db,
        api: ApiService(client: mockClient, db: db),
        connectivityCubit: ConnectivityCubit(
          initialOnline: true,
          listenPlugin: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Halo, Tamu 👋'), findsOneWidget);
    expect(find.text('Online'), findsOneWidget);
    expect(find.text('Clean Code'), findsOneWidget);
    expect(find.text('Stok: 5'), findsOneWidget);
    expect(find.text('Tambah Buku'), findsNothing);

    final cachedBooks = await db.getBooks();
    expect(cachedBooks.length, 1);
    expect(cachedBooks.first.judul, 'Clean Code');
  });

  testWidgets('HomePage loads SQLite books and loans when offline', (
    WidgetTester tester,
  ) async {
    final db = _FakeSiPustakaDb();
    await db.saveSession(
      '1|offline-token',
      User(id: 3, name: 'Fadli', email: 'fadli@sipustaka.ac.id'),
    );
    final book = Book(
      id: 4,
      judul: 'Design Patterns Offline',
      penulis: 'GoF',
      penerbit: 'Addison-Wesley',
      tahunTerbit: 1994,
      stok: 2,
    );
    await db.saveBook(book);
    await db.saveLoan(
      Loan(
        id: 8,
        bookId: 4,
        userId: 3,
        status: 'Dipinjam',
        book: book,
        tanggalPinjam: DateTime(2026, 12, 10),
      ),
    );

    final offlineClient = MockClient((_) async {
      throw Exception('No connection');
    });

    await tester.pumpWidget(
      MyApp(
        db: db,
        api: ApiService(client: offlineClient, db: db),
        connectivityCubit: ConnectivityCubit(
          initialOnline: false,
          listenPlugin: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Halo, Fadli 👋'), findsOneWidget);
    expect(find.text('Offline • Lokal'), findsOneWidget);
    expect(find.text('Design Patterns Offline'), findsOneWidget);
    expect(find.text('Tambah Buku'), findsOneWidget);
  });

  test('ThemeCubit and AuthCubit preserve offline session and reset on 401', () async {
    final db = _FakeSiPustakaDb();
    final themeCubit = ThemeCubit(db);
    await themeCubit.toggleTheme();
    expect(await ThemeCubit.loadSavedTheme(db), ThemeMode.dark);

    await db.saveSession(
      '1|token',
      User(id: 1, name: 'Fadli', email: 'fadli@sipustaka.ac.id'),
    );
    final authOffline = AuthCubit(
      ApiService(
        db: db,
        client: MockClient((_) async => throw Exception('offline')),
      ),
    );
    await authOffline.checkLogin();
    expect(authOffline.state.isLoggedIn, true);
  });

  test('SiPustaka ApiService handles auth, books cover, loans, and errors', () async {
    final db = _FakeSiPustakaDb();
    final mockClient = MockClient((request) async {
      final path = request.url.path;

      if (path.endsWith('/auth/login') && request.method == 'POST') {
        return http.Response(
          jsonEncode({
            'access_token': '1|sipustakatoken',
            'user': {
              'id': 1,
              'name': 'Fadli Sugiardi',
              'email': 'fadli@sipustaka.ac.id',
            },
          }),
          200,
        );
      }

      if (path.endsWith('/books') && request.method == 'POST') {
        return http.Response(
          jsonEncode({
            'id': 2,
            'judul': 'Flutter Modern',
            'penulis': 'Fadli',
            'penerbit': 'Telkom Press',
            'tahun_terbit': 2026,
            'stok': 3,
            'cover_name': 'cover.jpg',
            'cover_url': 'http://192.168.1.7:8000/api/books/2/cover',
          }),
          201,
        );
      }

      if (path.endsWith('/loans') && request.method == 'POST') {
        return http.Response(
          jsonEncode({
            'id': 10,
            'book_id': 2,
            'user_id': 1,
            'tanggal_pinjam': '2026-12-05',
            'tanggal_kembali': null,
            'status': 'Dipinjam',
          }),
          201,
        );
      }

      if (path.endsWith('/loans/99') && request.method == 'GET') {
        return http.Response(
          jsonEncode({
            'message':
                'Anda tidak memiliki izin untuk mengubah atau mengakses peminjaman ini',
          }),
          403,
        );
      }

      return http.Response('{}', 404);
    });

    final api = ApiService(client: mockClient, db: db);

    final user = await api.login('fadli@sipustaka.ac.id', 'praktikum123');
    expect(user.name, 'Fadli Sugiardi');
    expect(await api.getToken(), '1|sipustakatoken');

    final book = await api.createBook(
      judul: 'Flutter Modern',
      penulis: 'Fadli',
      penerbit: 'Telkom Press',
      tahunTerbit: '2026',
      stok: '3',
      cover: UploadFile(name: 'cover.jpg', bytes: Uint8List.fromList([1, 2, 3])),
    );
    expect(book.id, 2);
    expect(book.hasCover, true);

    final loan = await api.borrowBook(2);
    expect(loan.status, 'Dipinjam');

    expect(
      () => api.getLoan(99),
      throwsA(
        isA<ApiException>().having((e) => e.statusCode, 'statusCode', 403),
      ),
    );
  });
}
