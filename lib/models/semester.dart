class Semester {
  final int? id;
  final String nama;
  final String tahunAkademik;
  final String? tanggalMulai;
  final String? tanggalSelesai;
  final bool isActive;
  final String? createdAt;

  Semester({
    this.id,
    required this.nama,
    required this.tahunAkademik,
    this.tanggalMulai,
    this.tanggalSelesai,
    this.isActive = true,
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nama': nama,
      'tahun_akademik': tahunAkademik,
      'tanggal_mulai': tanggalMulai,
      'tanggal_selesai': tanggalSelesai,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt,
    };
  }

  factory Semester.fromMap(Map<String, dynamic> map) {
    return Semester(
      id: map['id'],
      nama: map['nama'],
      tahunAkademik: map['tahun_akademik'],
      tanggalMulai: map['tanggal_mulai'],
      tanggalSelesai: map['tanggal_selesai'],
      isActive: map['is_active'] == 1,
      createdAt: map['created_at'],
    );
  }
}
