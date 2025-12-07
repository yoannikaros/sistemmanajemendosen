class Nilai {
  final int? id;
  final int mataKuliahId;
  final int mahasiswaId;
  final double tugas;
  final double uts;
  final double uas;
  final double presensi;
  final double prosesKerja;
  final double hasilKerja;
  final double nilaiAkhir;
  final String? grade;
  final String? createdAt;
  final String? namaMahasiswa;
  final String? nim;

  Nilai({
    this.id,
    required this.mataKuliahId,
    required this.mahasiswaId,
    this.tugas = 0,
    this.uts = 0,
    this.uas = 0,
    this.presensi = 0,
    this.prosesKerja = 0,
    this.hasilKerja = 0,
    this.nilaiAkhir = 0,
    this.grade,
    this.createdAt,
    this.namaMahasiswa,
    this.nim,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'mata_kuliah_id': mataKuliahId,
      'mahasiswa_id': mahasiswaId,
      'tugas': tugas,
      'uts': uts,
      'uas': uas,
      'presensi': presensi,
      'proses_kerja': prosesKerja,
      'hasil_kerja': hasilKerja,
      'nilai_akhir': nilaiAkhir,
      'grade': grade,
      'created_at': createdAt,
    };
  }

  factory Nilai.fromMap(Map<String, dynamic> map) {
    return Nilai(
      id: map['id'],
      mataKuliahId: map['mata_kuliah_id'],
      mahasiswaId: map['mahasiswa_id'],
      tugas: (map['tugas'] ?? 0).toDouble(),
      uts: (map['uts'] ?? 0).toDouble(),
      uas: (map['uas'] ?? 0).toDouble(),
      presensi: (map['presensi'] ?? 0).toDouble(),
      prosesKerja: (map['proses_kerja'] ?? 0).toDouble(),
      hasilKerja: (map['hasil_kerja'] ?? 0).toDouble(),
      nilaiAkhir: (map['nilai_akhir'] ?? 0).toDouble(),
      grade: map['grade'],
      createdAt: map['created_at'],
      namaMahasiswa: map['nama_mahasiswa'],
      nim: map['nim'],
    );
  }

  static String calculateGrade(double nilaiAkhir) {
    if (nilaiAkhir >= 85) return 'A';
    if (nilaiAkhir >= 80) return 'A-';
    if (nilaiAkhir >= 75) return 'B+';
    if (nilaiAkhir >= 70) return 'B';
    if (nilaiAkhir >= 65) return 'B-';
    if (nilaiAkhir >= 60) return 'C+';
    if (nilaiAkhir >= 55) return 'C';
    if (nilaiAkhir >= 50) return 'C-';
    if (nilaiAkhir >= 45) return 'D';
    return 'E';
  }

  static double calculateNilaiAkhir({
    required double tugas,
    required double uts,
    required double uas,
    required double presensi,
    double prosesKerja = 0,
    double hasilKerja = 0,
  }) {
    // Bobot: Tugas 20%, UTS 20%, UAS 25%, Presensi 5%, Proses Kerja 15%, Hasil Kerja 15%
    return (tugas * 0.2) + (uts * 0.2) + (uas * 0.25) + (presensi * 0.05) + (prosesKerja * 0.15) + (hasilKerja * 0.15);
  }
}
