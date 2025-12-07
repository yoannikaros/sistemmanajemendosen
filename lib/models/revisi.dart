class Revisi {
  final int? id;
  final int bimbinganId;
  final int bab;
  final String deskripsiRevisi;
  final bool isSudahRevisi;
  final DateTime tanggalMulai;
  final DateTime? tanggalAkhir;
  final String? tahapan;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Revisi({
    this.id,
    required this.bimbinganId,
    required this.bab,
    required this.deskripsiRevisi,
    this.isSudahRevisi = false,
    required this.tanggalMulai,
    this.tanggalAkhir,
    this.tahapan,
    this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'bimbingan_id': bimbinganId,
      'bab': bab,
      'deskripsi_revisi': deskripsiRevisi,
      'is_sudah_revisi': isSudahRevisi ? 1 : 0,
      'tanggal_mulai': tanggalMulai.toIso8601String(),
      'tanggal_akhir': tanggalAkhir?.toIso8601String(),
      'tahapan': tahapan,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  factory Revisi.fromMap(Map<String, dynamic> map) {
    return Revisi(
      id: map['id']?.toInt(),
      bimbinganId: map['bimbingan_id']?.toInt() ?? 0,
      bab: map['bab']?.toInt() ?? 0,
      deskripsiRevisi: map['deskripsi_revisi'] ?? '',
      isSudahRevisi: (map['is_sudah_revisi'] ?? 0) == 1,
      tanggalMulai: DateTime.parse(map['tanggal_mulai'] ?? DateTime.now().toIso8601String()),
      tanggalAkhir: map['tanggal_akhir'] != null ? DateTime.parse(map['tanggal_akhir']) : null,
      tahapan: map['tahapan'],
      createdAt: map['created_at'] != null ? DateTime.parse(map['created_at']) : null,
      updatedAt: map['updated_at'] != null ? DateTime.parse(map['updated_at']) : null,
    );
  }

  Revisi copyWith({
    int? id,
    int? bimbinganId,
    int? bab,
    String? deskripsiRevisi,
    bool? isSudahRevisi,
    DateTime? tanggalMulai,
    DateTime? tanggalAkhir,
    String? tahapan,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Revisi(
      id: id ?? this.id,
      bimbinganId: bimbinganId ?? this.bimbinganId,
      bab: bab ?? this.bab,
      deskripsiRevisi: deskripsiRevisi ?? this.deskripsiRevisi,
      isSudahRevisi: isSudahRevisi ?? this.isSudahRevisi,
      tanggalMulai: tanggalMulai ?? this.tanggalMulai,
      tanggalAkhir: tanggalAkhir ?? this.tanggalAkhir,
      tahapan: tahapan ?? this.tahapan,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}