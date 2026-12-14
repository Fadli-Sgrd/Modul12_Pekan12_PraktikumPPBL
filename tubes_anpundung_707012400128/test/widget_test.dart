import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:tubes_anpundung_707012400128/cubits/auth_cubit.dart';
import 'package:tubes_anpundung_707012400128/cubits/auth_state.dart';
import 'package:tubes_anpundung_707012400128/cubits/connectivity_cubit.dart';
import 'package:tubes_anpundung_707012400128/cubits/theme_cubit.dart';
import 'package:tubes_anpundung_707012400128/main.dart';
import 'package:tubes_anpundung_707012400128/models/kategori.dart';
import 'package:tubes_anpundung_707012400128/models/laporan.dart';
import 'package:tubes_anpundung_707012400128/models/upload_file.dart';
import 'package:tubes_anpundung_707012400128/models/user.dart';
import 'package:tubes_anpundung_707012400128/services/api_service.dart';
import 'package:tubes_anpundung_707012400128/services/local_db.dart';

class _FakeAnpundungDb extends LocalDb {
  _FakeAnpundungDb() : super.test();

  String? _token;
  User? _user;
  final Map<String, String> _settings = {};
  final Map<int, Kategori> _kategoris = {};
  final Map<int, Laporan> _laporans = {};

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
  Future<void> replaceKategoris(List<Kategori> items) async {
    _kategoris.clear();
    for (final item in items) {
      _kategoris[item.id] = item;
    }
  }

  @override
  Future<List<Kategori>> getKategoris() async => _kategoris.values.toList();

  @override
  Future<void> replaceLaporans(List<Laporan> items) async {
    _laporans.clear();
    for (final item in items) {
      _laporans[item.id] = item;
    }
  }

  @override
  Future<void> saveLaporan(Laporan item) async {
    _laporans[item.id] = item;
  }

  @override
  Future<List<Laporan>> getLaporans({int? kategoriId}) async {
    return _laporans.values
        .where((l) => kategoriId == null || l.kategoriId == kategoriId)
        .toList()
      ..sort((a, b) => b.id.compareTo(a.id));
  }

  @override
  Future<void> deleteLaporan(int id) async {
    _laporans.remove(id);
  }
}

void main() {
  testWidgets('HomePage displays Anpundung laporans, kategoris, and SyncStatusBar', (
    WidgetTester tester,
  ) async {
    final db = _FakeAnpundungDb();
    final mockClient = MockClient((request) async {
      final path = request.url.path;
      if (path.endsWith('/kategoris') && request.method == 'GET') {
        return http.Response(
          jsonEncode({
            'data': [
              {
                'id': 1,
                'nama_kategori': 'Parkir Liar',
                'deskripsi': 'Pungutan parkir ilegal',
                'laporans_count': 1,
              },
            ],
          }),
          200,
        );
      }
      if (path.endsWith('/laporans') && request.method == 'GET') {
        return http.Response(
          jsonEncode({
            'data': [
              {
                'id': 1,
                'user_id': 2,
                'kategori_id': 1,
                'judul': 'Pungli Parkir Braga',
                'lokasi': 'Jl. Braga, Bandung',
                'deskripsi': 'Tarif parkir diminta Rp 20.000 tanpa karcis',
                'nominal': 20000,
                'status': 'Menunggu Verifikasi',
                'bukti_name': null,
                'bukti_url': null,
                'created_at': '2026-12-10T10:00:00.000000Z',
                'kategori': {
                  'id': 1,
                  'nama_kategori': 'Parkir Liar',
                  'laporans_count': 1,
                },
              },
            ],
          }),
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
    expect(find.text('Pungli Parkir Braga'), findsOneWidget);
    expect(find.text('Rp 20.000'), findsOneWidget);

    // Pindah ke tab Kategori Pungli (relasi data)
    await tester.tap(find.text('Kategori Pungli').last);
    await tester.pumpAndSettle();
    expect(find.text('Parkir Liar'), findsWidgets);

    // Cache SQLite terisi
    expect((await db.getKategoris()).length, 1);
    expect((await db.getLaporans()).length, 1);
  });

  testWidgets('HomePage displays cached session, kategoris, and laporans offline', (
    WidgetTester tester,
  ) async {
    final db = _FakeAnpundungDb();
    await db.saveSession(
      '1|anpundung-offline',
      const User(id: 5, name: 'Warga Bandung', email: 'warga@bandung.go.id'),
    );
    const kat = Kategori(
      id: 2,
      namaKategori: 'Layanan Publik',
      laporansCount: 1,
    );
    await db.replaceKategoris([kat]);
    await db.saveLaporan(
      const Laporan(
        id: 9,
        userId: 5,
        kategoriId: 2,
        judul: 'Laporan Tersimpan Offline',
        lokasi: 'Kecamatan Coblong',
        deskripsi: 'Data tetap tampil dari SQLite saat server mati.',
        nominal: 50000,
        status: 'Diproses',
        createdAt: '2026-12-12T08:00:00Z',
        kategori: kat,
      ),
    );

    final offlineClient = MockClient((_) async => throw Exception('offline'));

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

    expect(find.text('Halo, Warga Bandung 👋'), findsOneWidget);
    expect(find.text('Offline • Lokal'), findsOneWidget);
    expect(find.text('Laporan Tersimpan Offline'), findsOneWidget);
    expect(find.text('Milik Saya'), findsOneWidget);
  });

  test('ThemeCubit, AuthCubit offline/401, and ApiService CRUD work cleanly', () async {
    final db = _FakeAnpundungDb();
    final themeCubit = ThemeCubit(db);
    await themeCubit.toggleTheme();
    expect(await ThemeCubit.loadSavedTheme(db), ThemeMode.dark);

    await db.saveSession(
      '1|token',
      const User(id: 1, name: 'Fadli', email: 'fadli@mail.com'),
    );

    final authOffline = AuthCubit(
      ApiService(
        db: db,
        client: MockClient((_) async => throw Exception('offline')),
      ),
    );
    await authOffline.checkSession();
    expect(authOffline.state, isA<AuthAuthenticated>());

    final api = ApiService(
      db: db,
      client: MockClient((request) async {
        final path = request.url.path;
        if (path.endsWith('/laporans') && request.method == 'POST') {
          return http.Response(
            jsonEncode({
              'data': {
                'id': 12,
                'user_id': 1,
                'kategori_id': 1,
                'judul': 'Pungli Baru',
                'lokasi': 'Alun-Alun Bandung',
                'deskripsi': 'Oknum meminta biaya tambahan',
                'nominal': 15000,
                'status': 'Menunggu Verifikasi',
                'bukti_name': 'bukti.jpg',
                'bukti_url': 'http://192.168.1.7:8000/api/laporans/12/bukti',
                'created_at': '2026-12-14T10:00:00Z',
              },
            }),
            201,
          );
        }
        if (path.endsWith('/laporans/99') && request.method == 'DELETE') {
          return http.Response(
            jsonEncode({'message': 'Bukan milik Anda'}),
            403,
          );
        }
        return http.Response('{}', 404);
      }),
    );

    final created = await api.createLaporan(
      token: '1|token',
      kategoriId: 1,
      judul: 'Pungli Baru',
      lokasi: 'Alun-Alun Bandung',
      deskripsi: 'Oknum meminta biaya tambahan',
      nominal: 15000,
      bukti: UploadFile(name: 'bukti.jpg', bytes: Uint8List.fromList([1, 2, 3])),
    );
    expect(created.id, 12);
    expect(created.hasBukti, true);

    expect(
      () => api.deleteLaporan(token: '1|token', id: 99),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 403)),
    );
  });
}
