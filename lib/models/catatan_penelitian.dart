class CatatanPenelitian {
  final int? id;
  final int penelitianId;
  final String catatan;
  final String tanggal;
  final String? createdAt;

  CatatanPenelitian({
    this.id,
    required this.penelitianId,
    required this.catatan,
    required this.tanggal,
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'penelitian_id': penelitianId,
      'catatan': catatan,
      'tanggal': tanggal,
      'created_at': createdAt,
    };
  }

  factory CatatanPenelitian.fromMap(Map<String, dynamic> map) {
    return CatatanPenelitian(
      id: map['id'],
      penelitianId: map['penelitian_id'],
      catatan: map['catatan'],
      tanggal: map['tanggal'],
      createdAt: map['created_at'],
    );
  }
}