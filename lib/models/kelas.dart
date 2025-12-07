class Kelas {
  final int? id;
  final int mataKuliahId;
  final String nama;
  final String? deskripsi;
  final int? kapasitas;
  final String? jamMulai;
  final String? jamSelesai;
  final String? hari;
  final String? ruang;
  final String? createdAt;
  final String? namaMataKuliah;
  final int? jumlahMahasiswa;
  final String? fotoPath;

  Kelas({
    this.id,
    required this.mataKuliahId,
    required this.nama,
    this.deskripsi,
    this.kapasitas,
    this.jamMulai,
    this.jamSelesai,
    this.hari,
    this.ruang,
    this.createdAt,
    this.namaMataKuliah,
    this.jumlahMahasiswa,
    this.fotoPath,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'mata_kuliah_id': mataKuliahId,
      'nama': nama,
      'deskripsi': deskripsi,
      'kapasitas': kapasitas,
      'jam_mulai': jamMulai,
      'jam_selesai': jamSelesai,
      'hari': hari,
      'ruang': ruang,
      'created_at': createdAt,
      'foto_path': fotoPath,
    };
  }

  factory Kelas.fromMap(Map<String, dynamic> map) {
    return Kelas(
      id: map['id'],
      mataKuliahId: map['mata_kuliah_id'],
      nama: map['nama'],
      deskripsi: map['deskripsi'],
      kapasitas: map['kapasitas'],
      jamMulai: map['jam_mulai'],
      jamSelesai: map['jam_selesai'],
      hari: map['hari'],
      ruang: map['ruang'],
      createdAt: map['created_at'],
      namaMataKuliah: map['nama_mata_kuliah'],
      jumlahMahasiswa: map['jumlah_mahasiswa'],
      fotoPath: map['foto_path'],
    );
  }
}
