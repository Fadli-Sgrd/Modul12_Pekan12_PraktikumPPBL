import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/kategori.dart';
import '../models/laporan.dart';
import '../models/user.dart';

// ============================================================
// DATABASE LOKAL SQLITE ANPUNDUNG BANDUNG
// ============================================================
// Tabel:
// 1. session   -> token & profil pelapor (persistent login offline)
// 2. settings  -> preferensi tema (light/dark) & waktu last_sync
// 3. kategoris -> cache kategori pungli
// 4. laporans  -> cache laporan pengaduan pungli

class LocalDb {
  LocalDb._();

  @visibleForTesting
  LocalDb.test();

  static final LocalDb instance = LocalDb._();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, 'anpundung.db');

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
          CREATE TABLE kategoris (
            id INTEGER PRIMARY KEY,
            nama_kategori TEXT NOT NULL,
            deskripsi TEXT,
            laporans_count INTEGER NOT NULL,
            synced_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE laporans (
            id INTEGER PRIMARY KEY,
            user_id INTEGER NOT NULL,
            kategori_id INTEGER NOT NULL,
            judul TEXT NOT NULL,
            lokasi TEXT NOT NULL,
            deskripsi TEXT NOT NULL,
            nominal INTEGER NOT NULL,
            status TEXT NOT NULL,
            bukti_name TEXT,
            bukti_url TEXT,
            created_at TEXT NOT NULL,
            user_json TEXT,
            kategori_json TEXT,
            synced_at TEXT NOT NULL
          )
        ''');
      },
    );
    return _database!;
  }

  // ----------------------------------------------------------
  // 1. SESSION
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
  // 2. SETTINGS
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
  // 3. KATEGORIS
  // ----------------------------------------------------------

  Future<void> replaceKategoris(List<Kategori> items) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('kategoris');
      for (final item in items) {
        await txn.insert(
          'kategoris',
          item.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<List<Kategori>> getKategoris() async {
    final db = await database;
    final rows = await db.query('kategoris', orderBy: 'id ASC');
    return rows.map(Kategori.fromMap).toList();
  }

  // ----------------------------------------------------------
  // 4. LAPORANS
  // ----------------------------------------------------------

  Future<void> replaceLaporans(List<Laporan> items) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('laporans');
      for (final item in items) {
        await txn.insert(
          'laporans',
          item.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<void> saveLaporan(Laporan item) async {
    final db = await database;
    await db.insert(
      'laporans',
      item.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Laporan>> getLaporans({int? kategoriId}) async {
    final db = await database;
    final rows = await db.query(
      'laporans',
      where: kategoriId == null ? null : 'kategori_id = ?',
      whereArgs: kategoriId == null ? null : [kategoriId],
      orderBy: 'id DESC',
    );
    return rows.map(Laporan.fromMap).toList();
  }

  Future<void> deleteLaporan(int id) async {
    final db = await database;
    await db.delete('laporans', where: 'id = ?', whereArgs: [id]);
  }
}
