class Kategori {
  final int id;
  final String namaKategori;
  final String? deskripsi;
  final int laporansCount;

  const Kategori({
    required this.id,
    required this.namaKategori,
    this.deskripsi,
    this.laporansCount = 0,
  });

  factory Kategori.fromJson(Map<String, dynamic> json) {
    return Kategori(
      id: (json['id'] as num).toInt(),
      namaKategori: (json['nama_kategori'] ?? '').toString(),
      deskripsi: json['deskripsi']?.toString(),
      laporansCount: (json['laporans_count'] as num?)?.toInt() ?? 0,
    );
  }

  factory Kategori.fromMap(Map<String, dynamic> map) {
    return Kategori(
      id: int.parse(map['id'].toString()),
      namaKategori: (map['nama_kategori'] ?? '').toString(),
      deskripsi: map['deskripsi'] as String?,
      laporansCount: int.tryParse(map['laporans_count'].toString()) ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'nama_kategori': namaKategori,
        'deskripsi': deskripsi,
        'laporans_count': laporansCount,
        'synced_at': DateTime.now().toUtc().toIso8601String(),
      };

  Map<String, dynamic> toJson() => {
        'id': id,
        'nama_kategori': namaKategori,
        'deskripsi': deskripsi,
        'laporans_count': laporansCount,
      };
}
