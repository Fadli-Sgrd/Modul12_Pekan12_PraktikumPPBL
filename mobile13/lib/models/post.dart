import '../utils/helpers.dart';

// ============================================================
// MODEL POST (API + SQLITE)
// ============================================================

class Post {
  final int id;
  final int? userId; // pemilik artikel
  final String title;
  final String content;
  final String? fileName; // nama file lampiran
  final String? fileUrl; // alamat untuk membuka file lampiran
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Post({
    required this.id,
    required this.userId,
    required this.title,
    required this.content,
    this.fileName,
    this.fileUrl,
    this.createdAt,
    this.updatedAt,
  });

  factory Post.fromJson(Map<String, dynamic> json) {
    return Post(
      id: int.parse(json['id'].toString()),
      userId: int.tryParse(json['user_id']?.toString() ?? ''),
      title: json['title'] ?? '',
      content: json['content'] ?? '',
      fileName: json['file_name'],
      fileUrl: json['file_url'],
      createdAt: DateTime.tryParse(json['created_at'] ?? '')?.toLocal(),
      updatedAt: DateTime.tryParse(json['updated_at'] ?? '')?.toLocal(),
    );
  }

  factory Post.fromMap(Map<String, dynamic> map) {
    return Post(
      id: int.parse(map['id'].toString()),
      userId: map['user_id'] == null
          ? null
          : int.tryParse(map['user_id'].toString()),
      title: (map['title'] ?? '').toString(),
      content: (map['content'] ?? '').toString(),
      fileName: map['file_name'] as String?,
      fileUrl: map['file_url'] as String?,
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
      'user_id': userId,
      'title': title,
      'content': content,
      'file_name': fileName,
      'file_url': fileUrl,
      'created_at': createdAt?.toUtc().toIso8601String(),
      'updated_at': updatedAt?.toUtc().toIso8601String(),
      'synced_at': DateTime.now().toUtc().toIso8601String(),
    };
  }

  /// Apakah artikel punya file lampiran?
  bool get hasFile => fileUrl != null && fileUrl!.isNotEmpty;

  /// Apakah lampirannya berupa gambar?
  bool get hasImage => hasFile && isImageFile(fileName ?? '');

  /// URL gambar + versi, agar gambar lama tidak tertahan di cache
  /// setelah file diganti.
  String get imageUrl => '$fileUrl?v=${updatedAt?.millisecondsSinceEpoch}';
}
