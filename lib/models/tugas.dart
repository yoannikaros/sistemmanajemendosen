class Tugas {
  final int? id;
  final int kelasId;
  final int? pertemuanId;
  final String judul;
  final String? deskripsi;
  final String? deadline;
  final String? filePdf;
  final String? createdAt;
  final int? pertemuanKe;
  final String? tanggalPertemuan;
  final String? namaKelas;
  final String kategori; // Tugas Biasa atau Tugas Besar

  Tugas({
    this.id,
    required this.kelasId,
    this.pertemuanId,
    required this.judul,
    this.deskripsi,
    this.deadline,
    this.filePdf,
    this.createdAt,
    this.pertemuanKe,
    this.tanggalPertemuan,
    this.namaKelas,
    this.kategori = 'Tugas Biasa', // Default value
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'kelas_id': kelasId,
      'pertemuan_id': pertemuanId,
      'judul': judul,
      'deskripsi': deskripsi,
      'deadline': deadline,
      'file_pdf': filePdf,
      'created_at': createdAt,
      'kategori': kategori,
    };
  }

  factory Tugas.fromMap(Map<String, dynamic> map) {
    return Tugas(
      id: map['id'],
      kelasId: map['kelas_id'],
      pertemuanId: map['pertemuan_id'],
      judul: map['judul'],
      deskripsi: map['deskripsi'],
      deadline: map['deadline'],
      filePdf: map['file_pdf'],
      createdAt: map['created_at'],
      pertemuanKe: map['pertemuan_ke'],
      tanggalPertemuan: map['tanggal_pertemuan'],
      namaKelas: map['nama_kelas'],
      kategori: map['kategori'] ?? 'Tugas Biasa',
    );
  }

  bool get isOverdue {
    if (deadline == null) return false;
    return DateTime.parse(deadline!).isBefore(DateTime.now());
  }
}
