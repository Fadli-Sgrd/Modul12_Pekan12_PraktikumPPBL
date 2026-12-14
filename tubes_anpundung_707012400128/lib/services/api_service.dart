import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/kategori.dart';
import '../models/laporan.dart';
import '../models/upload_file.dart';
import '../models/user.dart';
import 'local_db.dart';

class ApiException implements Exception {
  final int? statusCode;
  final String message;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class ApiService {
  final String baseUrl;
  final http.Client _client;
  final LocalDb db;

  ApiService({
    this.baseUrl = ApiConfig.baseUrl,
    http.Client? client,
    LocalDb? db,
  })  : _client = client ?? http.Client(),
        db = db ?? LocalDb.instance;

  Map<String, String> _headers({String? token, bool isJson = true}) {
    return {
      'Accept': 'application/json',
      if (isJson) 'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Future<Map<String, dynamic>> _send(Future<http.Response> req) async {
    try {
      final response = await req.timeout(ApiConfig.timeout);
      return _decodeResponse(response);
    } on TimeoutException {
      throw const ApiException(
        'Koneksi timeout. Pastikan server Laravel aktif dan dapat diakses.',
      );
    } on SocketException {
      throw const ApiException(
        'Tidak dapat terhubung ke server. Periksa Wi-Fi dan IP server.',
      );
    } on http.ClientException catch (e) {
      throw ApiException('Gagal menghubungi server: ${e.message}');
    }
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    Map<String, dynamic> body = {};
    if (response.body.isNotEmpty) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        body = decoded;
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    }

    throw ApiException(
      _extractErrorMessage(response.statusCode, body),
      statusCode: response.statusCode,
    );
  }

  String _extractErrorMessage(int statusCode, Map<String, dynamic> body) {
    final errors = body['errors'];
    if (errors is Map && errors.isNotEmpty) {
      final firstList = errors.values.first;
      if (firstList is List && firstList.isNotEmpty) {
        return firstList.first.toString();
      }
    }

    final rawMsg = body['message']?.toString();
    switch (statusCode) {
      case 401:
        return rawMsg ?? 'Sesi berakhir atau email/password salah (401).';
      case 403:
        return rawMsg ?? 'Anda tidak berhak melakukan aksi ini (403).';
      case 404:
        return rawMsg ?? 'Data tidak ditemukan (404).';
      case 409:
        return rawMsg ?? 'Data bentrok / sudah terdaftar (409).';
      case 422:
        return rawMsg ?? 'Input tidak valid (422).';
      default:
        return rawMsg ?? 'Terjadi kesalahan server ($statusCode).';
    }
  }

  // ================== AUTH ==================

  Future<({User user, String token})> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    final res = await _send(
      _client.post(
        Uri.parse('$baseUrl/auth/register'),
        headers: _headers(),
        body: jsonEncode({
          'name': name,
          'email': email,
          'password': password,
          'password_confirmation': passwordConfirmation,
        }),
      ),
    );
    final user = User.fromJson(res['user'] as Map<String, dynamic>);
    final token = (res['token'] ?? '').toString();
    if (token.isNotEmpty) {
      await db.saveSession(token, user);
    }
    return (user: user, token: token);
  }

  Future<({User user, String token})> login({
    required String email,
    required String password,
  }) async {
    final res = await _send(
      _client.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: _headers(),
        body: jsonEncode({
          'email': email,
          'password': password,
        }),
      ),
    );
    final user = User.fromJson(res['user'] as Map<String, dynamic>);
    final token = (res['token'] ?? '').toString();
    if (token.isNotEmpty) {
      await db.saveSession(token, user);
    }
    return (user: user, token: token);
  }

  Future<User> me(String token) async {
    final res = await _send(
      _client.get(
        Uri.parse('$baseUrl/auth/me'),
        headers: _headers(token: token),
      ),
    );
    final data = (res['user'] ?? res['data'] ?? res) as Map<String, dynamic>;
    final user = User.fromJson(data);
    await db.updateSessionUser(user);
    return user;
  }

  Future<void> logout(String token) async {
    try {
      await _send(
        _client.post(
          Uri.parse('$baseUrl/auth/logout'),
          headers: _headers(token: token),
        ),
      );
    } finally {
      await db.clearSession();
    }
  }

  // ================== KATEGORI ==================

  Future<List<Kategori>> getKategoris() async {
    final res = await _send(
      _client.get(
        Uri.parse('$baseUrl/kategoris'),
        headers: _headers(),
      ),
    );
    final list = (res['data'] as List<dynamic>? ?? []);
    return list
        .map((e) => Kategori.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Kategori> createKategori({
    required String token,
    required String namaKategori,
    String? deskripsi,
  }) async {
    final res = await _send(
      _client.post(
        Uri.parse('$baseUrl/kategoris'),
        headers: _headers(token: token),
        body: jsonEncode({
          'nama_kategori': namaKategori,
          'deskripsi': ?deskripsi,
        }),
      ),
    );
    return Kategori.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<Kategori> updateKategori({
    required String token,
    required int id,
    required String namaKategori,
    String? deskripsi,
  }) async {
    final res = await _send(
      _client.patch(
        Uri.parse('$baseUrl/kategoris/$id'),
        headers: _headers(token: token),
        body: jsonEncode({
          'nama_kategori': namaKategori,
          'deskripsi': ?deskripsi,
        }),
      ),
    );
    return Kategori.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<void> deleteKategori({
    required String token,
    required int id,
  }) async {
    await _send(
      _client.delete(
        Uri.parse('$baseUrl/kategoris/$id'),
        headers: _headers(token: token),
      ),
    );
  }

  // ================== LAPORAN PUNGLI ==================

  Future<List<Laporan>> getLaporans({int? kategoriId}) async {
    final uri = kategoriId == null
        ? Uri.parse('$baseUrl/laporans')
        : Uri.parse('$baseUrl/laporans?kategori_id=$kategoriId');
    final res = await _send(
      _client.get(uri, headers: _headers()),
    );
    final list = (res['data'] as List<dynamic>? ?? []);
    return list
        .map((e) => Laporan.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Laporan> getLaporanDetail(int id) async {
    final res = await _send(
      _client.get(
        Uri.parse('$baseUrl/laporans/$id'),
        headers: _headers(),
      ),
    );
    return Laporan.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<Laporan> createLaporan({
    required String token,
    required int kategoriId,
    required String judul,
    required String lokasi,
    required String deskripsi,
    required int nominal,
    UploadFile? bukti,
  }) async {
    return _sendMultipart(
      method: 'POST',
      uri: Uri.parse('$baseUrl/laporans'),
      token: token,
      fields: {
        'kategori_id': kategoriId.toString(),
        'judul': judul,
        'lokasi': lokasi,
        'deskripsi': deskripsi,
        'nominal': nominal.toString(),
      },
      bukti: bukti,
    );
  }

  Future<Laporan> updateLaporan({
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
    return _sendMultipart(
      method: 'POST',
      uri: Uri.parse('$baseUrl/laporans/$id'),
      token: token,
      fields: {
        '_method': 'PATCH',
        'kategori_id': kategoriId.toString(),
        'judul': judul,
        'lokasi': lokasi,
        'deskripsi': deskripsi,
        'nominal': nominal.toString(),
        'status': status,
        if (hapusBukti) 'hapus_bukti': '1',
      },
      bukti: bukti,
    );
  }

  Future<void> deleteLaporan({
    required String token,
    required int id,
  }) async {
    await _send(
      _client.delete(
        Uri.parse('$baseUrl/laporans/$id'),
        headers: _headers(token: token),
      ),
    );
  }

  Future<Laporan> _sendMultipart({
    required String method,
    required Uri uri,
    required String token,
    required Map<String, String> fields,
    UploadFile? bukti,
  }) async {
    try {
      final request = http.MultipartRequest(method, uri);
      request.headers.addAll(_headers(token: token, isJson: false));
      request.fields.addAll(fields);
      if (bukti != null) {
        request.files.add(
          http.MultipartFile.fromBytes(
            'bukti',
            bukti.bytes,
            filename: bukti.name,
          ),
        );
      }

      final streamed = await _client.send(request).timeout(ApiConfig.timeout);
      final response = await http.Response.fromStream(streamed);
      final decoded = _decodeResponse(response);
      return Laporan.fromJson(decoded['data'] as Map<String, dynamic>);
    } on TimeoutException {
      throw const ApiException(
        'Upload timeout. Pastikan koneksi stabil dan server aktif.',
      );
    } on SocketException {
      throw const ApiException(
        'Tidak dapat terhubung ke server. Periksa Wi-Fi dan IP server.',
      );
    } on http.ClientException catch (e) {
      throw ApiException('Gagal mengirim data: ${e.message}');
    }
  }
}
