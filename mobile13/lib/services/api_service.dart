import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/post.dart';
import '../models/upload_file.dart';
import '../models/user.dart';
import 'local_db.dart';

// ============================================================
// API SERVICE (INTEGRASI REST API + SQLITE TOKEN)
// ============================================================

class ApiException implements Exception {
  final String message;
  final int statusCode; // 0 artinya tidak bisa terhubung ke server

  ApiException(this.message, this.statusCode);

  @override
  String toString() => message;
}

class ApiService {
  final http.Client client;
  final LocalDb db;

  ApiService({http.Client? client, LocalDb? db})
      : client = client ?? http.Client(),
        db = db ?? LocalDb.instance;

  Future<String?> getToken() => db.getToken();

  Future<void> removeToken() => db.clearSession();

  Uri _url(String path) => Uri.parse('${ApiConfig.baseUrl}$path');

  Future<Map<String, String>> _headers({bool withToken = false}) async {
    final headers = {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    if (withToken) {
      final token = await getToken();
      if (token != null) headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Future<dynamic> _send(Future<http.Response> Function() request) async {
    http.Response response;
    try {
      response = await request().timeout(const Duration(seconds: 10));
    } catch (_) {
      throw ApiException(
        'Tidak bisa terhubung ke server.\n'
        'Pastikan Laravel berjalan di ${ApiConfig.baseUrl}',
        0,
      );
    }

    dynamic data;
    try {
      data = response.body.isEmpty ? null : jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data;
    }

    String message = 'Terjadi kesalahan (kode ${response.statusCode})';
    if (data is Map && data['message'] == 'Unauthenticated.') {
      message = 'Sesi login habis, silakan login ulang';
    } else if (data is Map && data['errors'] is Map) {
      final errors = data['errors'] as Map;
      message = errors.values.map((e) => (e as List).first).join('\n');
    } else if (data is Map && data['message'] != null) {
      message = data['message'].toString();
    }
    throw ApiException(message, response.statusCode);
  }

  Future<void> register(String name, String email, String password) async {
    await _send(() async => client.post(
          _url('/auth/register'),
          headers: await _headers(),
          body: jsonEncode({
            'name': name,
            'email': email,
            'password': password,
          }),
        ));
  }

  Future<User> login(String email, String password) async {
    final data = await _send(() async => client.post(
          _url('/auth/login'),
          headers: await _headers(),
          body: jsonEncode({'email': email, 'password': password}),
        ));

    final user = User.fromJson(data['user']);
    await db.saveSession(data['access_token'], user);
    return user;
  }

  Future<User> getMe() async {
    final data = await _send(() async => client.get(
          _url('/auth/me'),
          headers: await _headers(withToken: true),
        ));
    final user = User.fromJson(data);
    await db.updateSessionUser(user);
    return user;
  }

  Future<void> logout() async {
    try {
      await _send(() async => client.post(
            _url('/auth/logout'),
            headers: await _headers(withToken: true),
          ));
    } finally {
      await db.clearSession();
    }
  }

  Future<List<Post>> getPosts() async {
    final data = await _send(() async => client.get(
          _url('/posts'),
          headers: await _headers(),
        ));
    return (data as List).map((item) => Post.fromJson(item)).toList();
  }

  Future<Post> getPost(int id) async {
    final data = await _send(() async => client.get(
          _url('/posts/$id'),
          headers: await _headers(),
        ));
    return Post.fromJson(data);
  }

  Future<http.Response> _sendMultipart(
    String path,
    Map<String, String> fields,
    UploadFile? file,
  ) async {
    final request = http.MultipartRequest('POST', _url(path));

    final headers = await _headers(withToken: true);
    headers.remove('Content-Type');
    request.headers.addAll(headers);

    request.fields.addAll(fields);

    if (file != null) {
      request.files.add(http.MultipartFile.fromBytes(
        'file',
        file.bytes,
        filename: file.name,
      ));
    }

    final streamed = await client.send(request);
    return http.Response.fromStream(streamed);
  }

  Future<Post> createPost(
    String title,
    String content, {
    UploadFile? file,
  }) async {
    final data = await _send(() => _sendMultipart(
          '/posts',
          {'title': title, 'content': content},
          file,
        ));
    return Post.fromJson(data);
  }

  Future<Post> updatePost(
    int id,
    String title,
    String content, {
    UploadFile? file,
    bool removeFile = false,
  }) async {
    final fields = <String, String>{
      '_method': 'PATCH',
      'title': title,
      'content': content,
    };
    if (removeFile) fields['remove_file'] = '1';

    final data = await _send(
      () => _sendMultipart('/posts/$id', fields, file),
    );
    return Post.fromJson(data);
  }

  Future<void> deletePost(int id) async {
    await _send(() async => client.delete(
          _url('/posts/$id'),
          headers: await _headers(withToken: true),
        ));
  }
}
