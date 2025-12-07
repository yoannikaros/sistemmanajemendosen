class MataKuliah {
  final int? id;
  final int semesterId;
  final int prodiId;
  final int angkatanId;
  final String nama;
  final String? kode;
  final int? sks;
  final String? createdAt;

  MataKuliah({
    this.id,
    required this.semesterId,
    required this.prodiId,
    required this.angkatanId,
    required this.nama,
    this.kode,
    this.sks,
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'semester_id': semesterId,
      'prodi_id': prodiId,
      'angkatan_id': angkatanId,
      'nama': nama,
      'kode': kode,
      'sks': sks,
      'created_at': createdAt,
    };
  }

  factory MataKuliah.fromMap(Map<String, dynamic> map) {
    return MataKuliah(
      id: map['id'],
      semesterId: map['semester_id'],
      prodiId: map['prodi_id'],
      angkatanId: map['angkatan_id'],
      nama: map['nama'],
      kode: map['kode'],
      sks: map['sks'],
      createdAt: map['created_at'],
    );
  }
}
