class DokumentasiKelas {
  final int? id;
  final int kelasId;
  final int pertemuanId;
  final String judul;
  final String? deskripsi;
  final String? fotoPath;
  final DateTime tanggalDibuat;
  final DateTime? tanggalDiperbarui;

  DokumentasiKelas({
    this.id,
    required this.kelasId,
    required this.pertemuanId,
    required this.judul,
    this.deskripsi,
    this.fotoPath,
    required this.tanggalDibuat,
    this.tanggalDiperbarui,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'kelas_id': kelasId,
      'pertemuan_id': pertemuanId,
      'judul': judul,
      'deskripsi': deskripsi,
      'foto_path': fotoPath,
      'tanggal_dibuat': tanggalDibuat.toIso8601String(),
      'tanggal_diperbarui': tanggalDiperbarui?.toIso8601String(),
    };
  }

  factory DokumentasiKelas.fromMap(Map<String, dynamic> map) {
    return DokumentasiKelas(
      id: map['id']?.toInt(),
      kelasId: map['kelas_id']?.toInt() ?? 0,
      pertemuanId: map['pertemuan_id']?.toInt() ?? 0,
      judul: map['judul'] ?? '',
      deskripsi: map['deskripsi'],
      fotoPath: map['foto_path'],
      tanggalDibuat: DateTime.parse(map['tanggal_dibuat']),
      tanggalDiperbarui: map['tanggal_diperbarui'] != null 
          ? DateTime.parse(map['tanggal_diperbarui']) 
          : null,
    );
  }

  DokumentasiKelas copyWith({
    int? id,
    int? kelasId,
    int? pertemuanId,
    String? judul,
    String? deskripsi,
    String? fotoPath,
    DateTime? tanggalDibuat,
    DateTime? tanggalDiperbarui,
  }) {
    return DokumentasiKelas(
      id: id ?? this.id,
      kelasId: kelasId ?? this.kelasId,
      pertemuanId: pertemuanId ?? this.pertemuanId,
      judul: judul ?? this.judul,
      deskripsi: deskripsi ?? this.deskripsi,
      fotoPath: fotoPath ?? this.fotoPath,
      tanggalDibuat: tanggalDibuat ?? this.tanggalDibuat,
      tanggalDiperbarui: tanggalDiperbarui ?? this.tanggalDiperbarui,
    );
  }
}