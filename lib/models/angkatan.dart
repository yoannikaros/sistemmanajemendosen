class Angkatan {
  final int? id;
  final int prodiId;
  final int tahun;
  final int jumlahMahasiswa;
  final String? createdAt;
  final String? namaProdi;

  Angkatan({
    this.id,
    required this.prodiId,
    required this.tahun,
    this.jumlahMahasiswa = 0,
    this.createdAt,
    this.namaProdi,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'prodi_id': prodiId,
      'tahun': tahun,
      'jumlah_mahasiswa': jumlahMahasiswa,
      'created_at': createdAt,
    };
  }

  factory Angkatan.fromMap(Map<String, dynamic> map) {
    return Angkatan(
      id: map['id'],
      prodiId: map['prodi_id'],
      tahun: map['tahun'],
      jumlahMahasiswa: map['jumlah_mahasiswa'] ?? 0,
      createdAt: map['created_at'],
      namaProdi: map['nama_prodi'],
    );
  }
}
