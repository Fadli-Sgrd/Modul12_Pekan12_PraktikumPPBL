import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/post.dart';
import '../models/user.dart';

// ============================================================
// DATABASE LOKAL SQLITE
// ============================================================
// Menyimpan 3 hal secara lokal di HP:
// 1. session  -> token & profil user agar tetap login saat offline
// 2. settings -> preferensi tema & waktu sinkronisasi terakhir
// 3. posts    -> cache artikel agar tetap bisa dibaca saat offline

class LocalDb {
  LocalDb._();

  @visibleForTesting
  LocalDb.test();

  static final LocalDb instance = LocalDb._();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, 'blog_post.db');

    _database = await openDatabase(
      fullPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE session (
            id INTEGER PRIMARY KEY,
            token TEXT NOT NULL,
            user_id INTEGER NOT NULL,
            name TEXT NOT NULL,
            email TEXT NOT NULL,
            login_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE settings (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE posts (
            id INTEGER PRIMARY KEY,
            user_id INTEGER,
            title TEXT NOT NULL,
            content TEXT NOT NULL,
            file_name TEXT,
            file_url TEXT,
            created_at TEXT,
            updated_at TEXT,
            synced_at TEXT NOT NULL
          )
        ''');
      },
    );
    return _database!;
  }

  // ----------------------------------------------------------
  // 1. SESSION (TOKEN + PROFIL USER)
  // ----------------------------------------------------------

  Future<void> saveSession(String token, User user) async {
    final db = await database;
    await db.insert(
      'session',
      {
        'id': 1,
        'token': token,
        'user_id': user.id,
        'name': user.name,
        'email': user.email,
        'login_at': DateTime.now().toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> getToken() async {
    final db = await database;
    final rows = await db.query('session', where: 'id = 1', limit: 1);
    if (rows.isEmpty) return null;
    return rows.first['token'] as String?;
  }

  Future<User?> getSessionUser() async {
    final db = await database;
    final rows = await db.query('session', where: 'id = 1', limit: 1);
    if (rows.isEmpty) return null;
    return User.fromMap(rows.first);
  }

  Future<void> updateSessionUser(User user) async {
    final db = await database;
    await db.update(
      'session',
      {'user_id': user.id, 'name': user.name, 'email': user.email},
      where: 'id = 1',
    );
  }

  Future<void> clearSession() async {
    final db = await database;
    await db.delete('session');
  }

  // ----------------------------------------------------------
  // 2. SETTINGS (TEMA & WAKTU SINKRONISASI)
  // ----------------------------------------------------------

  Future<String?> getSetting(String key) async {
    final db = await database;
    final rows = await db.query(
      'settings',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> saveSetting(String key, String value) async {
    final db = await database;
    await db.insert(
      'settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<DateTime?> getLastSync() async {
    final raw = await getSetting('last_sync');
    if (raw == null) return null;
    return DateTime.tryParse(raw)?.toLocal();
  }

  Future<void> saveLastSync(DateTime time) async {
    await saveSetting('last_sync', time.toUtc().toIso8601String());
  }

  // ----------------------------------------------------------
  // 3. POSTS (CACHE ARTIKEL OFFLINE)
  // ----------------------------------------------------------

  Future<void> replacePosts(List<Post> posts) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('posts');
      for (final post in posts) {
        await txn.insert(
          'posts',
          post.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<void> savePost(Post post) async {
    final db = await database;
    await db.insert(
      'posts',
      post.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Post>> getPosts() async {
    final db = await database;
    final rows = await db.query('posts', orderBy: 'id DESC');
    return rows.map(Post.fromMap).toList();
  }

  Future<Post?> getPost(int id) async {
    final db = await database;
    final rows = await db.query(
      'posts',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Post.fromMap(rows.first);
  }

  Future<void> deletePost(int id) async {
    final db = await database;
    await db.delete('posts', where: 'id = ?', whereArgs: [id]);
  }
}
