class Penelitian {
  final int? id;
  final String judul;
  final String? deskripsi;
  final String? target;
  final int progress;
  final String status;
  final String? createdAt;

  Penelitian({
    this.id,
    required this.judul,
    this.deskripsi,
    this.target,
    this.progress = 0,
    this.status = 'Aktif',
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'judul': judul,
      'deskripsi': deskripsi,
      'target': target,
      'progress': progress,
      'status': status,
      'created_at': createdAt,
    };
  }

  factory Penelitian.fromMap(Map<String, dynamic> map) {
    return Penelitian(
      id: map['id'],
      judul: map['judul'],
      deskripsi: map['deskripsi'],
      target: map['target'],
      progress: map['progress'] ?? 0,
      status: map['status'] ?? 'Aktif',
      createdAt: map['created_at'],
    );
  }
}
