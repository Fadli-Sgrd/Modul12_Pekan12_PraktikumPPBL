import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:mobile13/cubits/auth_cubit.dart';
import 'package:mobile13/cubits/connectivity_cubit.dart';
import 'package:mobile13/cubits/theme_cubit.dart';
import 'package:mobile13/main.dart';
import 'package:mobile13/models/post.dart';
import 'package:mobile13/models/upload_file.dart';
import 'package:mobile13/models/user.dart';
import 'package:mobile13/services/api_service.dart';
import 'package:mobile13/services/local_db.dart';

class _FakeLocalDb extends LocalDb {
  _FakeLocalDb() : super.test();

  String? _token;
  User? _user;
  final Map<String, String> _settings = {};
  final Map<int, Post> _posts = {};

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
  Future<void> replacePosts(List<Post> posts) async {
    _posts.clear();
    for (final post in posts) {
      _posts[post.id] = post;
    }
  }

  @override
  Future<void> savePost(Post post) async {
    _posts[post.id] = post;
  }

  @override
  Future<List<Post>> getPosts() async {
    final list = _posts.values.toList()..sort((a, b) => b.id.compareTo(a.id));
    return list;
  }

  @override
  Future<Post?> getPost(int id) async => _posts[id];

  @override
  Future<void> deletePost(int id) async {
    _posts.remove(id);
  }
}

void main() {
  testWidgets('HomePage displays SyncStatusBar and posts synced into SQLite', (
    WidgetTester tester,
  ) async {
    final db = _FakeLocalDb();
    final mockClient = MockClient((request) async {
      if (request.url.path.endsWith('/posts') && request.method == 'GET') {
        return http.Response(
          jsonEncode([
            {
              'id': 1,
              'user_id': 1,
              'title': 'Belajar Konsumsi API + SQLite',
              'content': 'Isi artikel pengujian Flutter offline-first.',
              'file_name': null,
              'file_url': null,
              'created_at': '2026-11-14T10:00:00.000000Z',
              'updated_at': '2026-11-14T10:00:00.000000Z',
            },
          ]),
          200,
          headers: {'content-type': 'application/json'},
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
    expect(find.text('Belajar Konsumsi API + SQLite'), findsOneWidget);
    expect(find.text('Tulis Post'), findsOneWidget);

    // Pastikan cache SQLite terisi
    final cached = await db.getPosts();
    expect(cached.length, 1);
    expect(cached.first.title, 'Belajar Konsumsi API + SQLite');
  });

  testWidgets('HomePage keeps cached session and posts when offline', (
    WidgetTester tester,
  ) async {
    final db = _FakeLocalDb();
    await db.saveSession(
      '1|cachedtoken',
      User(id: 7, name: 'Fadli', email: 'fadli@mail.com'),
    );
    await db.savePost(
      Post(
        id: 5,
        userId: 7,
        title: 'Artikel Tersimpan Offline',
        content: 'Masih terbaca walau server mati.',
      ),
    );
    await db.saveLastSync(DateTime(2026, 12, 14, 9, 30));

    final offlineClient = MockClient((_) async {
      throw Exception('Network unreachable');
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
    expect(find.text('Artikel Tersimpan Offline'), findsOneWidget);
    expect(find.text('Milik saya'), findsOneWidget);
  });

  test('ThemeCubit persists light/dark setting and AuthCubit handles 401 vs offline', () async {
    final db = _FakeLocalDb();
    final themeCubit = ThemeCubit(db);
    expect(themeCubit.state, ThemeMode.light);

    await themeCubit.toggleTheme();
    expect(themeCubit.state, ThemeMode.dark);
    expect(await ThemeCubit.loadSavedTheme(db), ThemeMode.dark);

    // Offline non-401 menjaga sesi
    await db.saveSession(
      '1|token',
      User(id: 1, name: 'Budi', email: 'budi@mail.com'),
    );
    final authOffline = AuthCubit(
      ApiService(
        db: db,
        client: MockClient((_) async => throw Exception('offline')),
      ),
    );
    await authOffline.checkLogin();
    expect(authOffline.state.isLoggedIn, true);
    expect(authOffline.state.user?.name, 'Budi');

    // 401 menghapus sesi lokal
    final authExpired = AuthCubit(
      ApiService(
        db: db,
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({'message': 'Unauthenticated.'}),
            401,
          ),
        ),
      ),
    );
    await authExpired.checkLogin();
    expect(authExpired.state.isLoggedIn, false);
    expect(await db.getToken(), isNull);
  });

  test('ApiService parses login session, posts CRUD, and HTTP errors', () async {
    final db = _FakeLocalDb();
    final mockClient = MockClient((request) async {
      final path = request.url.path;

      if (path.endsWith('/auth/login') && request.method == 'POST') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        if (body['password'] != 'praktikum123') {
          return http.Response(
            jsonEncode({'message': 'Email atau password salah'}),
            401,
          );
        }
        return http.Response(
          jsonEncode({
            'access_token': '1|testtoken',
            'user': {
              'id': 1,
              'name': 'Budi Santoso',
              'email': 'budi@example.com',
            },
          }),
          200,
        );
      }

      if (path.endsWith('/auth/register') && request.method == 'POST') {
        return http.Response(
          jsonEncode({'message': 'Email sudah terdaftar'}),
          409,
        );
      }

      if (path.endsWith('/posts') && request.method == 'POST') {
        return http.Response(
          jsonEncode({
            'id': 10,
            'user_id': 1,
            'title': 'Upload Dari Flutter',
            'content': 'Konten multipart',
            'file_name': 'foto.jpg',
            'file_url': 'http://192.168.1.7:8000/api/posts/10/file',
            'created_at': '2026-11-15T10:00:00.000000Z',
            'updated_at': '2026-11-15T10:00:00.000000Z',
          }),
          201,
        );
      }

      if (path.endsWith('/posts/99') && request.method == 'DELETE') {
        return http.Response(
          jsonEncode({
            'message': 'Anda tidak memiliki izin untuk mengubah post ini',
          }),
          403,
        );
      }

      return http.Response('{}', 404);
    });

    final api = ApiService(client: mockClient, db: db);

    expect(
      () => api.login('budi@example.com', 'salah'),
      throwsA(
        isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401),
      ),
    );

    final user = await api.login('budi@example.com', 'praktikum123');
    expect(user.name, 'Budi Santoso');
    expect(await api.getToken(), '1|testtoken');
    expect((await db.getSessionUser())?.email, 'budi@example.com');

    expect(
      () => api.register('Budi', 'budi@example.com', 'praktikum123'),
      throwsA(
        isA<ApiException>().having((e) => e.statusCode, 'statusCode', 409),
      ),
    );

    final created = await api.createPost(
      'Upload Dari Flutter',
      'Konten multipart',
      file: UploadFile(name: 'foto.jpg', bytes: Uint8List.fromList([1, 2, 3])),
    );
    expect(created.id, 10);
    expect(created.hasImage, true);

    expect(
      () => api.deletePost(99),
      throwsA(
        isA<ApiException>().having((e) => e.statusCode, 'statusCode', 403),
      ),
    );
  });
}
