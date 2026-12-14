// ============================================================
// MODEL BOOK (KATALOG BUKU - API + SQLITE)
// ============================================================

class Book {
  final int id;
  final String judul;
  final String penulis;
  final String penerbit;
  final int tahunTerbit;
  final int stok;
  final String? coverName;
  final String? coverUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Book({
    required this.id,
    required this.judul,
    required this.penulis,
    required this.penerbit,
    required this.tahunTerbit,
    required this.stok,
    this.coverName,
    this.coverUrl,
    this.createdAt,
    this.updatedAt,
  });

  factory Book.fromJson(Map<String, dynamic> json) {
    return Book(
      id: int.parse(json['id'].toString()),
      judul: json['judul'] ?? '',
      penulis: json['penulis'] ?? '',
      penerbit: json['penerbit'] ?? '',
      tahunTerbit: int.tryParse(json['tahun_terbit'].toString()) ?? 0,
      stok: int.tryParse(json['stok'].toString()) ?? 0,
      coverName: json['cover_name'],
      coverUrl: json['cover_url'],
      createdAt: DateTime.tryParse(json['created_at'] ?? '')?.toLocal(),
      updatedAt: DateTime.tryParse(json['updated_at'] ?? '')?.toLocal(),
    );
  }

  factory Book.fromMap(Map<String, dynamic> map) {
    return Book(
      id: int.parse(map['id'].toString()),
      judul: (map['judul'] ?? '').toString(),
      penulis: (map['penulis'] ?? '').toString(),
      penerbit: (map['penerbit'] ?? '').toString(),
      tahunTerbit: int.tryParse(map['tahun_terbit'].toString()) ?? 0,
      stok: int.tryParse(map['stok'].toString()) ?? 0,
      coverName: map['cover_name'] as String?,
      coverUrl: map['cover_url'] as String?,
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
      'judul': judul,
      'penulis': penulis,
      'penerbit': penerbit,
      'tahun_terbit': tahunTerbit,
      'stok': stok,
      'cover_name': coverName,
      'cover_url': coverUrl,
      'created_at': createdAt?.toUtc().toIso8601String(),
      'updated_at': updatedAt?.toUtc().toIso8601String(),
      'synced_at': DateTime.now().toUtc().toIso8601String(),
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'judul': judul,
      'penulis': penulis,
      'penerbit': penerbit,
      'tahun_terbit': tahunTerbit,
      'stok': stok,
      'cover_name': coverName,
      'cover_url': coverUrl,
      'created_at': createdAt?.toUtc().toIso8601String(),
      'updated_at': updatedAt?.toUtc().toIso8601String(),
    };
  }

  bool get hasCover => coverUrl != null && coverUrl!.isNotEmpty;

  String get coverImageUrl =>
      '$coverUrl?v=${updatedAt?.millisecondsSinceEpoch ?? 0}';
}
