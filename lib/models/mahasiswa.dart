class Mahasiswa {
  final int? id;
  final String nim;
  final String nama;
  final int prodiId;
  final int angkatanId;
  final String? email;
  final String? noHp;
  final String? createdAt;
  final String? namaProdi;
  final int? tahunAngkatan;

  Mahasiswa({
    this.id,
    required this.nim,
    required this.nama,
    required this.prodiId,
    required this.angkatanId,
    this.email,
    this.noHp,
    this.createdAt,
    this.namaProdi,
    this.tahunAngkatan,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nim': nim,
      'nama': nama,
      'prodi_id': prodiId,
      'angkatan_id': angkatanId,
      'email': email,
      'no_hp': noHp,
      'created_at': createdAt,
    };
  }

  factory Mahasiswa.fromMap(Map<String, dynamic> map) {
    return Mahasiswa(
      id: map['id'],
      nim: map['nim'],
      nama: map['nama'],
      prodiId: map['prodi_id'],
      angkatanId: map['angkatan_id'],
      email: map['email'],
      noHp: map['no_hp'],
      createdAt: map['created_at'],
      namaProdi: map['nama_prodi'],
      tahunAngkatan: map['tahun_angkatan'],
    );
  }
}
