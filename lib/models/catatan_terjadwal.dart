class CatatanTerjadwal {
  final int? id;
  final String judul;
  final String isi;
  final String kategori;
  final String? tanggal;
  final String? waktuPengingat;
  final bool isSelesai;
  final String createdAt;
  final String? updatedAt;
  final bool isLooping;
  final String? loopType; // 'daily', 'weekly', 'monthly'
  final String? loopDays; // JSON string untuk hari-hari yang dipilih
  final String? loopEndDate; // Tanggal berakhir looping
  final int? parentId; // ID catatan induk untuk catatan yang di-generate

  CatatanTerjadwal({
    this.id,
    required this.judul,
    required this.isi,
    required this.kategori,
    this.tanggal,
    this.waktuPengingat,
    this.isSelesai = false,
    required this.createdAt,
    this.updatedAt,
    this.isLooping = false,
    this.loopType,
    this.loopDays,
    this.loopEndDate,
    this.parentId,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'judul': judul,
      'isi': isi,
      'kategori': kategori,
      'tanggal': tanggal,
      'waktu_pengingat': waktuPengingat,
      'is_selesai': isSelesai ? 1 : 0,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'is_looping': isLooping ? 1 : 0,
      'loop_type': loopType,
      'loop_days': loopDays,
      'loop_end_date': loopEndDate,
      'parent_id': parentId,
    };
  }

  factory CatatanTerjadwal.fromMap(Map<String, dynamic> map) {
    return CatatanTerjadwal(
      id: map['id']?.toInt(),
      judul: map['judul'] ?? '',
      isi: map['isi'] ?? '',
      kategori: map['kategori'] ?? '',
      tanggal: map['tanggal'],
      waktuPengingat: map['waktu_pengingat'],
      isSelesai: (map['is_selesai'] ?? 0) == 1,
      createdAt: map['created_at'] ?? '',
      updatedAt: map['updated_at'],
      isLooping: (map['is_looping'] ?? 0) == 1,
      loopType: map['loop_type'],
      loopDays: map['loop_days'],
      loopEndDate: map['loop_end_date'],
      parentId: map['parent_id']?.toInt(),
    );
  }

  CatatanTerjadwal copyWith({
    int? id,
    String? judul,
    String? isi,
    String? kategori,
    String? tanggal,
    String? waktuPengingat,
    bool? isSelesai,
    String? createdAt,
    String? updatedAt,
    bool? isLooping,
    String? loopType,
    String? loopDays,
    String? loopEndDate,
    int? parentId,
  }) {
    return CatatanTerjadwal(
      id: id ?? this.id,
      judul: judul ?? this.judul,
      isi: isi ?? this.isi,
      kategori: kategori ?? this.kategori,
      tanggal: tanggal ?? this.tanggal,
      waktuPengingat: waktuPengingat ?? this.waktuPengingat,
      isSelesai: isSelesai ?? this.isSelesai,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isLooping: isLooping ?? this.isLooping,
      loopType: loopType ?? this.loopType,
      loopDays: loopDays ?? this.loopDays,
      loopEndDate: loopEndDate ?? this.loopEndDate,
      parentId: parentId ?? this.parentId,
    );
  }

  @override
  String toString() {
    return 'CatatanTerjadwal{id: $id, judul: $judul, isi: $isi, kategori: $kategori, tanggal: $tanggal, waktuPengingat: $waktuPengingat, isSelesai: $isSelesai, createdAt: $createdAt, updatedAt: $updatedAt, isLooping: $isLooping, loopType: $loopType, loopDays: $loopDays, loopEndDate: $loopEndDate, parentId: $parentId}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CatatanTerjadwal &&
        other.id == id &&
        other.judul == judul &&
        other.isi == isi &&
        other.kategori == kategori &&
        other.tanggal == tanggal &&
        other.waktuPengingat == waktuPengingat &&
        other.isSelesai == isSelesai &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt &&
        other.isLooping == isLooping &&
        other.loopType == loopType &&
        other.loopDays == loopDays &&
        other.loopEndDate == loopEndDate &&
        other.parentId == parentId;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        judul.hashCode ^
        isi.hashCode ^
        kategori.hashCode ^
        tanggal.hashCode ^
        waktuPengingat.hashCode ^
        isSelesai.hashCode ^
        createdAt.hashCode ^
        updatedAt.hashCode ^
        isLooping.hashCode ^
        loopType.hashCode ^
        loopDays.hashCode ^
        loopEndDate.hashCode ^
        parentId.hashCode;
  }
}