class DokumenPenelitian {
  final int? id;
  final int penelitianId;
  final String nama;
  final String filePath;
  final String? deskripsi;
  final String? tanggalUpload;
  final String? createdAt;

  DokumenPenelitian({
    this.id,
    required this.penelitianId,
    required this.nama,
    required this.filePath,
    this.deskripsi,
    this.tanggalUpload,
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'penelitian_id': penelitianId,
      'nama': nama,
      'file_path': filePath,
      'deskripsi': deskripsi,
      'tanggal_upload': tanggalUpload,
      'created_at': createdAt,
    };
  }

  factory DokumenPenelitian.fromMap(Map<String, dynamic> map) {
    return DokumenPenelitian(
      id: map['id'],
      penelitianId: map['penelitian_id'],
      nama: map['nama'],
      filePath: map['file_path'],
      deskripsi: map['deskripsi'],
      tanggalUpload: map['tanggal_upload'],
      createdAt: map['created_at'],
    );
  }
}