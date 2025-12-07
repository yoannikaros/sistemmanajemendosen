class Prodi {
  final int? id;
  final String nama;
  final String? kode;
  final String jenjang;
  final String? createdAt;

  Prodi({
    this.id,
    required this.nama,
    this.kode,
    this.jenjang = 'S1',
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nama': nama,
      'kode': kode,
      'jenjang': jenjang,
      'created_at': createdAt,
    };
  }

  factory Prodi.fromMap(Map<String, dynamic> map) {
    return Prodi(
      id: map['id'],
      nama: map['nama'],
      kode: map['kode'],
      jenjang: map['jenjang'] ?? 'S1',
      createdAt: map['created_at'],
    );
  }
}
