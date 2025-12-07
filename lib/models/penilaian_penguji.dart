class KriteriaPenilaian {
  final int? id;
  final String nama;
  final String deskripsi;
  final int bobot;
  final String? createdAt;

  KriteriaPenilaian({
    this.id,
    required this.nama,
    required this.deskripsi,
    required this.bobot,
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nama': nama,
      'deskripsi': deskripsi,
      'bobot': bobot,
      'created_at': createdAt,
    };
  }

  factory KriteriaPenilaian.fromMap(Map<String, dynamic> map) {
    return KriteriaPenilaian(
      id: map['id'],
      nama: map['nama'],
      deskripsi: map['deskripsi'],
      bobot: map['bobot'],
      createdAt: map['created_at'],
    );
  }
}

class PenilaianPenguji {
  final int? id;
  final int bimbinganId;
  final int kriteriaId;
  final double nilai;
  final String? catatan;
  final String tahapan;
  final String? createdAt;
  final String? updatedAt;
  
  // Additional fields for joined data
  final String? kriteriaNama;
  final String? kriteriaDeskripsi;
  final int? kriteriaBobot;

  PenilaianPenguji({
    this.id,
    required this.bimbinganId,
    required this.kriteriaId,
    required this.nilai,
    this.catatan,
    this.tahapan = 'Seminar',
    this.createdAt,
    this.updatedAt,
    this.kriteriaNama,
    this.kriteriaDeskripsi,
    this.kriteriaBobot,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'bimbingan_id': bimbinganId,
      'kriteria_id': kriteriaId,
      'nilai': nilai,
      'catatan': catatan,
      'tahapan': tahapan,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  factory PenilaianPenguji.fromMap(Map<String, dynamic> map) {
    return PenilaianPenguji(
      id: map['id'],
      bimbinganId: map['bimbingan_id'],
      kriteriaId: map['kriteria_id'],
      nilai: (map['nilai'] as num).toDouble(),
      catatan: map['catatan'],
      tahapan: map['tahapan'] ?? 'Seminar',
      createdAt: map['created_at'],
      updatedAt: map['updated_at'],
      kriteriaNama: map['kriteria_nama'],
      kriteriaDeskripsi: map['kriteria_deskripsi'],
      kriteriaBobot: map['kriteria_bobot'],
    );
  }

  // Helper method to calculate weighted score
  double get weightedScore {
    if (kriteriaBobot == null) return 0;
    return (nilai * kriteriaBobot!) / 100;
  }
}

class HasilPenilaian {
  final double nilaiAkhir;
  final String grade;
  final List<PenilaianPenguji> detailPenilaian;

  HasilPenilaian({
    required this.nilaiAkhir,
    required this.grade,
    required this.detailPenilaian,
  });

  static String calculateGrade(double nilaiAkhir) {
    if (nilaiAkhir >= 80) return 'A';
    if (nilaiAkhir >= 75) return 'AB';
    if (nilaiAkhir >= 70) return 'B';
    if (nilaiAkhir >= 65) return 'BC';
    if (nilaiAkhir >= 60) return 'C';
    if (nilaiAkhir >= 55) return 'CD';
    if (nilaiAkhir >= 40) return 'D';
    return 'E';
  }
}