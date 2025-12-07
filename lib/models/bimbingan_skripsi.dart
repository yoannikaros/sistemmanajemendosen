class BimbinganSkripsi {
  final int? id;
  final int mahasiswaId;
  final String judulSkripsi;
  final String status;
  final int targetPertemuan;
  final int jumlahPertemuan;
  final int progressPersen;
  final String? createdAt;
  final String? lastBimbinganDate;
  final String? namaMahasiswa;
  final String? nim;
  final String? prodiNama;
  final int? angkatanTahun;
  final bool needsReminder;
  final int? prodiId;
  final int? angkatanId;
  final String tahapan;
  final String kategori;
  final String? tanggalSeminar;
  final String? tanggalSidang;

  BimbinganSkripsi({
    this.id,
    required this.mahasiswaId,
    required this.judulSkripsi,
    this.status = 'Aktif',
    this.targetPertemuan = 8,
    this.jumlahPertemuan = 0,
    this.progressPersen = 0,
    this.createdAt,
    this.lastBimbinganDate,
    this.namaMahasiswa,
    this.nim,
    this.prodiNama,
    this.angkatanTahun,
    this.needsReminder = false,
    this.prodiId,
    this.angkatanId,
    this.tahapan = 'Proposal',
    this.kategori = 'Bimbingan',
    this.tanggalSeminar,
    this.tanggalSidang,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'mahasiswa_id': mahasiswaId,
      'judul_skripsi': judulSkripsi,
      'status': status,
      'target_pertemuan': targetPertemuan,
      'jumlah_pertemuan': jumlahPertemuan,
      'progress_persen': progressPersen,
      'created_at': createdAt,
      'last_bimbingan_date': lastBimbinganDate,
      'tahapan': tahapan,
      'kategori': kategori,
      'tanggal_seminar': tanggalSeminar,
      'tanggal_sidang': tanggalSidang,
    };
  }

  factory BimbinganSkripsi.fromMap(Map<String, dynamic> map) {
    return BimbinganSkripsi(
      id: map['id'],
      mahasiswaId: map['mahasiswa_id'],
      judulSkripsi: map['judul_skripsi'],
      status: map['status'] ?? 'Aktif',
      targetPertemuan: map['target_pertemuan'] ?? 8,
      jumlahPertemuan: map['jumlah_pertemuan'] ?? 0,
      progressPersen: map['progress_persen'] ?? 0,
      createdAt: map['created_at'],
      lastBimbinganDate: map['last_bimbingan_date'],
      namaMahasiswa: map['nama_mahasiswa'],
      nim: map['nim'],
      prodiNama: map['prodi_nama'],
      angkatanTahun: map['angkatan_tahun'] is String 
          ? int.tryParse(map['angkatan_tahun']) 
          : map['angkatan_tahun'],
      needsReminder: map['needs_reminder'] == 1,
      prodiId: map['prodi_id'],
      angkatanId: map['angkatan_id'],
      tahapan: map['tahapan'] ?? 'Proposal',
      kategori: map['kategori'] ?? 'Bimbingan',
      tanggalSeminar: map['tanggal_seminar'],
      tanggalSidang: map['tanggal_sidang'],
    );
  }

  double get progressRatio => jumlahPertemuan / targetPertemuan;
  bool get isTargetReached => jumlahPertemuan >= targetPertemuan;
  String get progressText => '$jumlahPertemuan/$targetPertemuan pertemuan';
}

class LogBimbingan {
  final int? id;
  final int bimbinganSkripsiId;
  final String tanggal;
  final String catatan;
  final String? dokumenPath;
  final String? fotoPath;
  final String? createdAt;

  LogBimbingan({
    this.id,
    required this.bimbinganSkripsiId,
    required this.tanggal,
    required this.catatan,
    this.dokumenPath,
    this.fotoPath,
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'bimbingan_skripsi_id': bimbinganSkripsiId,
      'tanggal': tanggal,
      'catatan': catatan,
      'dokumen_path': dokumenPath,
      'foto_path': fotoPath,
      'created_at': createdAt,
    };
  }

  factory LogBimbingan.fromMap(Map<String, dynamic> map) {
    return LogBimbingan(
      id: map['id'],
      bimbinganSkripsiId: map['bimbingan_skripsi_id'],
      tanggal: map['tanggal'],
      catatan: map['catatan'],
      dokumenPath: map['dokumen_path'],
      fotoPath: map['foto_path'],
      createdAt: map['created_at'],
    );
  }
}

class LogPenyusunanSkripsi {
  final int? id;
  final int bimbinganSkripsiId;
  final String tanggal;
  final String bab;
  final int progress;
  final String catatan;
  final String? filePath;
  final String status;
  final String? revisi;
  final String? createdAt;

  LogPenyusunanSkripsi({
    this.id,
    required this.bimbinganSkripsiId,
    required this.tanggal,
    required this.bab,
    required this.progress,
    required this.catatan,
    this.filePath,
    this.status = 'Pending',
    this.revisi,
    this.createdAt,
  });

  factory LogPenyusunanSkripsi.fromMap(Map<String, dynamic> map) {
    return LogPenyusunanSkripsi(
      id: map['id'] as int?,
      bimbinganSkripsiId: map['bimbingan_skripsi_id'] as int,
      tanggal: map['tanggal'] as String,
      bab: map['bab'] as String,
      progress: map['progress'] as int,
      catatan: map['catatan'] as String,
      filePath: map['file_path'] as String?,
      status: map['status'] as String? ?? 'Pending',
      revisi: map['revisi'] as String?,
      createdAt: map['created_at'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'bimbingan_skripsi_id': bimbinganSkripsiId,
      'tanggal': tanggal,
      'bab': bab,
      'progress': progress,
      'catatan': catatan,
      'file_path': filePath,
      'status': status,
      'revisi': revisi,
      'created_at': createdAt,
    };
  }
}
