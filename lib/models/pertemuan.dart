class Pertemuan {
  final int? id;
  final int mataKuliahId;
  final int pertemuanKe;
  final String tanggal;
  final String? materi;
  final String? createdAt;

  Pertemuan({
    this.id,
    required this.mataKuliahId,
    required this.pertemuanKe,
    required this.tanggal,
    this.materi,
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'mata_kuliah_id': mataKuliahId,
      'pertemuan_ke': pertemuanKe,
      'tanggal': tanggal,
      'materi': materi,
      'created_at': createdAt,
    };
  }

  factory Pertemuan.fromMap(Map<String, dynamic> map) {
    return Pertemuan(
      id: map['id'],
      mataKuliahId: map['mata_kuliah_id'],
      pertemuanKe: map['pertemuan_ke'],
      tanggal: map['tanggal'],
      materi: map['materi'],
      createdAt: map['created_at'],
    );
  }
}
