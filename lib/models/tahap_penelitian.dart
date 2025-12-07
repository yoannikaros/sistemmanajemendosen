class TahapPenelitian {
  final int? id;
  final int penelitianId;
  final String tahapan;
  final String? catatan;
  final String? tanggal;
  final bool selesai;
  final String? createdAt;

  TahapPenelitian({
    this.id,
    required this.penelitianId,
    required this.tahapan,
    this.catatan,
    this.tanggal,
    this.selesai = false,
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'penelitian_id': penelitianId,
      'tahapan': tahapan,
      'catatan': catatan,
      'tanggal': tanggal,
      'selesai': selesai ? 1 : 0,
      'created_at': createdAt,
    };
  }

  factory TahapPenelitian.fromMap(Map<String, dynamic> map) {
    return TahapPenelitian(
      id: map['id'],
      penelitianId: map['penelitian_id'],
      tahapan: map['tahapan'],
      catatan: map['catatan'],
      tanggal: map['tanggal'],
      selesai: map['selesai'] == 1,
      createdAt: map['created_at'],
    );
  }
}