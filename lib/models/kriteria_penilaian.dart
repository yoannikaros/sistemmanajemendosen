class KriteriaPenilaian {
  final int? id;
  final String nama;
  final String deskripsi;
  final double bobot;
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
      bobot: map['bobot']?.toDouble() ?? 0.0,
      createdAt: map['created_at'],
    );
  }
}

class PenilaianPenguji {
  final int? id;
  final int bimbinganSkripsiId;
  final int kriteriaPenilaianId;
  final double nilai;
  final String? catatan;
  final String? createdAt;
  final String? namakriteria;
  final double? bobotKriteria;

  PenilaianPenguji({
    this.id,
    required this.bimbinganSkripsiId,
    required this.kriteriaPenilaianId,
    required this.nilai,
    this.catatan,
    this.createdAt,
    this.namakriteria,
    this.bobotKriteria,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'bimbingan_skripsi_id': bimbinganSkripsiId,
      'kriteria_penilaian_id': kriteriaPenilaianId,
      'nilai': nilai,
      'catatan': catatan,
      'created_at': createdAt,
    };
  }

  factory PenilaianPenguji.fromMap(Map<String, dynamic> map) {
    return PenilaianPenguji(
      id: map['id'],
      bimbinganSkripsiId: map['bimbingan_skripsi_id'],
      kriteriaPenilaianId: map['kriteria_penilaian_id'],
      nilai: map['nilai']?.toDouble() ?? 0.0,
      catatan: map['catatan'],
      createdAt: map['created_at'],
      namakriteria: map['nama_kriteria'],
      bobotKriteria: map['bobot_kriteria']?.toDouble(),
    );
  }

  // Helper method untuk menghitung nilai berbobot
  double get nilaiBerbobot => nilai * (bobotKriteria ?? 0.0) / 100;

  // Helper method untuk mendapatkan grade berdasarkan nilai
  String get grade {
    if (nilai >= 80) return 'A';
    if (nilai >= 75) return 'AB';
    if (nilai >= 70) return 'B';
    if (nilai >= 65) return 'BC';
    if (nilai >= 60) return 'C';
    if (nilai >= 55) return 'CD';
    if (nilai >= 40) return 'D';
    return 'E';
  }
}