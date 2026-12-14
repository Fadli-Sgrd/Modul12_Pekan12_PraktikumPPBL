import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/book.dart';
import '../models/loan.dart';
import '../models/user.dart';

// ============================================================
// DATABASE LOKAL SQLITE SIPUSTAKA
// ============================================================
// Tabel:
// 1. session  -> token & profil user agar tetap login offline
// 2. settings -> tema (light/dark) & waktu sinkronisasi terakhir
// 3. books    -> cache katalog buku untuk mode offline
// 4. loans    -> cache daftar peminjaman milik user

class LocalDb {
  LocalDb._();

  @visibleForTesting
  LocalDb.test();

  static final LocalDb instance = LocalDb._();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, 'sipustaka.db');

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
          CREATE TABLE books (
            id INTEGER PRIMARY KEY,
            judul TEXT NOT NULL,
            penulis TEXT NOT NULL,
            penerbit TEXT NOT NULL,
            tahun_terbit INTEGER NOT NULL,
            stok INTEGER NOT NULL,
            cover_name TEXT,
            cover_url TEXT,
            created_at TEXT,
            updated_at TEXT,
            synced_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE loans (
            id INTEGER PRIMARY KEY,
            book_id INTEGER NOT NULL,
            user_id INTEGER NOT NULL,
            tanggal_pinjam TEXT,
            tanggal_kembali TEXT,
            status TEXT NOT NULL,
            book_json TEXT,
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
  // 3. BOOKS (CACHE KATALOG)
  // ----------------------------------------------------------

  Future<void> replaceBooks(List<Book> books) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('books');
      for (final book in books) {
        await txn.insert(
          'books',
          book.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<void> saveBook(Book book) async {
    final db = await database;
    await db.insert(
      'books',
      book.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Book>> getBooks() async {
    final db = await database;
    final rows = await db.query('books', orderBy: 'id DESC');
    return rows.map(Book.fromMap).toList();
  }

  Future<void> deleteBook(int id) async {
    final db = await database;
    await db.delete('books', where: 'id = ?', whereArgs: [id]);
  }

  // ----------------------------------------------------------
  // 4. LOANS (CACHE PEMINJAMAN)
  // ----------------------------------------------------------

  Future<void> replaceLoans(List<Loan> loans) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('loans');
      for (final loan in loans) {
        await txn.insert(
          'loans',
          loan.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<void> saveLoan(Loan loan) async {
    final db = await database;
    await db.insert(
      'loans',
      loan.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Loan>> getLoans({int? userId}) async {
    final db = await database;
    final rows = await db.query(
      'loans',
      where: userId == null ? null : 'user_id = ?',
      whereArgs: userId == null ? null : [userId],
      orderBy: 'id DESC',
    );
    return rows.map(Loan.fromMap).toList();
  }

  Future<void> deleteLoan(int id) async {
    final db = await database;
    await db.delete('loans', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clearLoans() async {
    final db = await database;
    await db.delete('loans');
  }
}
