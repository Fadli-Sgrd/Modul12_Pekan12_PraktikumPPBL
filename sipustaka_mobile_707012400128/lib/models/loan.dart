import 'dart:convert';

import 'book.dart';

// ============================================================
// MODEL LOAN (PEMINJAMAN BUKU - API + SQLITE)
// ============================================================

class Loan {
  final int id;
  final int bookId;
  final int userId;
  final DateTime? tanggalPinjam;
  final DateTime? tanggalKembali;
  final String status; // "Dipinjam" / "Dikembalikan"
  final Book? book;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Loan({
    required this.id,
    required this.bookId,
    required this.userId,
    required this.status,
    this.tanggalPinjam,
    this.tanggalKembali,
    this.book,
    this.createdAt,
    this.updatedAt,
  });

  factory Loan.fromJson(Map<String, dynamic> json) {
    return Loan(
      id: int.parse(json['id'].toString()),
      bookId: int.parse(json['book_id'].toString()),
      userId: int.parse(json['user_id'].toString()),
      tanggalPinjam: DateTime.tryParse(json['tanggal_pinjam'] ?? ''),
      tanggalKembali: DateTime.tryParse(json['tanggal_kembali'] ?? ''),
      status: json['status'] ?? 'Dipinjam',
      book: json['book'] is Map<String, dynamic>
          ? Book.fromJson(json['book'] as Map<String, dynamic>)
          : null,
      createdAt: DateTime.tryParse(json['created_at'] ?? '')?.toLocal(),
      updatedAt: DateTime.tryParse(json['updated_at'] ?? '')?.toLocal(),
    );
  }

  factory Loan.fromMap(Map<String, dynamic> map) {
    Book? parsedBook;
    final rawBookJson = map['book_json'] as String?;
    if (rawBookJson != null && rawBookJson.isNotEmpty) {
      try {
        parsedBook = Book.fromJson(
          jsonDecode(rawBookJson) as Map<String, dynamic>,
        );
      } catch (_) {
        parsedBook = null;
      }
    }

    return Loan(
      id: int.parse(map['id'].toString()),
      bookId: int.parse(map['book_id'].toString()),
      userId: int.parse(map['user_id'].toString()),
      tanggalPinjam: map['tanggal_pinjam'] != null
          ? DateTime.tryParse(map['tanggal_pinjam'].toString())
          : null,
      tanggalKembali: map['tanggal_kembali'] != null
          ? DateTime.tryParse(map['tanggal_kembali'].toString())
          : null,
      status: (map['status'] ?? 'Dipinjam').toString(),
      book: parsedBook,
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString())?.toLocal()
          : null,
      updatedAt: map['updated_at'] != null
          ? DateTime.tryParse(map['updated_at'].toString())?.toLocal()
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'book_id': bookId,
      'user_id': userId,
      'tanggal_pinjam': tanggalPinjam?.toIso8601String(),
      'tanggal_kembali': tanggalKembali?.toIso8601String(),
      'status': status,
      'book_json': book == null ? null : jsonEncode(book!.toJson()),
      'created_at': createdAt?.toUtc().toIso8601String(),
      'updated_at': updatedAt?.toUtc().toIso8601String(),
      'synced_at': DateTime.now().toUtc().toIso8601String(),
    };
  }

  bool get isDipinjam => status == 'Dipinjam';
}
