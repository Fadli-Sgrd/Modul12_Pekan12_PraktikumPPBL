import 'dart:convert';

import 'kategori.dart';
import 'user.dart';

class Laporan {
  final int id;
  final int userId;
  final int kategoriId;
  final String judul;
  final String lokasi;
  final String deskripsi;
  final int nominal;
  final String status;
  final String? buktiName;
  final String? buktiUrl;
  final String createdAt;
  final User? user;
  final Kategori? kategori;

  const Laporan({
    required this.id,
    required this.userId,
    required this.kategoriId,
    required this.judul,
    required this.lokasi,
    required this.deskripsi,
    required this.nominal,
    required this.status,
    this.buktiName,
    this.buktiUrl,
    required this.createdAt,
    this.user,
    this.kategori,
  });

  factory Laporan.fromJson(Map<String, dynamic> json) {
    return Laporan(
      id: (json['id'] as num).toInt(),
      userId: (json['user_id'] as num).toInt(),
      kategoriId: (json['kategori_id'] as num).toInt(),
      judul: (json['judul'] ?? '').toString(),
      lokasi: (json['lokasi'] ?? '').toString(),
      deskripsi: (json['deskripsi'] ?? '').toString(),
      nominal: (json['nominal'] as num?)?.toInt() ?? 0,
      status: (json['status'] ?? 'Menunggu Verifikasi').toString(),
      buktiName: json['bukti_name']?.toString(),
      buktiUrl: json['bukti_url']?.toString(),
      createdAt: (json['created_at'] ?? '').toString(),
      user: json['user'] is Map<String, dynamic>
          ? User.fromJson(json['user'] as Map<String, dynamic>)
          : null,
      kategori: json['kategori'] is Map<String, dynamic>
          ? Kategori.fromJson(json['kategori'] as Map<String, dynamic>)
          : null,
    );
  }

  factory Laporan.fromMap(Map<String, dynamic> map) {
    User? parsedUser;
    final rawUser = map['user_json'] as String?;
    if (rawUser != null && rawUser.isNotEmpty) {
      try {
        parsedUser = User.fromJson(jsonDecode(rawUser) as Map<String, dynamic>);
      } catch (_) {}
    }

    Kategori? parsedKategori;
    final rawKategori = map['kategori_json'] as String?;
    if (rawKategori != null && rawKategori.isNotEmpty) {
      try {
        parsedKategori = Kategori.fromJson(
          jsonDecode(rawKategori) as Map<String, dynamic>,
        );
      } catch (_) {}
    }

    return Laporan(
      id: int.parse(map['id'].toString()),
      userId: int.parse(map['user_id'].toString()),
      kategoriId: int.parse(map['kategori_id'].toString()),
      judul: (map['judul'] ?? '').toString(),
      lokasi: (map['lokasi'] ?? '').toString(),
      deskripsi: (map['deskripsi'] ?? '').toString(),
      nominal: int.tryParse(map['nominal'].toString()) ?? 0,
      status: (map['status'] ?? 'Menunggu Verifikasi').toString(),
      buktiName: map['bukti_name'] as String?,
      buktiUrl: map['bukti_url'] as String?,
      createdAt: (map['created_at'] ?? '').toString(),
      user: parsedUser,
      kategori: parsedKategori,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'user_id': userId,
        'kategori_id': kategoriId,
        'judul': judul,
        'lokasi': lokasi,
        'deskripsi': deskripsi,
        'nominal': nominal,
        'status': status,
        'bukti_name': buktiName,
        'bukti_url': buktiUrl,
        'created_at': createdAt,
        'user_json': user == null ? null : jsonEncode(user!.toJson()),
        'kategori_json':
            kategori == null ? null : jsonEncode(kategori!.toJson()),
        'synced_at': DateTime.now().toUtc().toIso8601String(),
      };

  bool get hasBukti => buktiUrl != null && buktiUrl!.isNotEmpty;
}
