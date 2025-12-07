import 'dart:io';
import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/nilai.dart';
import 'database_helper.dart';

class ExcelHelper {
  // Konversi angka ke ABCDE dengan sistem baru: E, D, CD, C, BC, B, AB, A
  static String _konversiAngkaKeABCDE(dynamic nilai) {
    if (nilai == null) return '-';
    if (!(nilai is num)) return nilai.toString();
    
    final double nilaiDouble = nilai as double;
    if (nilaiDouble >= 80) return 'A';
    if (nilaiDouble >= 75) return 'AB';
    if (nilaiDouble >= 70) return 'B';
    if (nilaiDouble >= 65) return 'BC';
    if (nilaiDouble >= 60) return 'C';
    if (nilaiDouble >= 55) return 'CD';
    if (nilaiDouble >= 40) return 'D';
    return 'E';
  }
  
  // Method untuk mengambil data kehadiran yang benar berdasarkan kelas
  static Future<Map<int, Map<String, dynamic>>> _getKehadiranDataByKelas(int kelasId) async {
    final databaseHelper = DatabaseHelper.instance;
    final db = await databaseHelper.database;
    
    // Query untuk mendapatkan data kehadiran setiap mahasiswa di kelas tersebut
    final result = await db.rawQuery('''
      SELECT 
        km.mahasiswa_id,
        COUNT(DISTINCT p.id) as total_pertemuan,
        COUNT(CASE WHEN kk.hadir = 1 THEN 1 END) as total_hadir,
        COUNT(CASE WHEN kk.hadir = 0 THEN 1 END) as total_tidak_hadir
      FROM kelas_mahasiswa km
      LEFT JOIN pertemuan p ON p.mata_kuliah_id = (
        SELECT mata_kuliah_id FROM kelas WHERE id = ?
      )
      LEFT JOIN kehadiran_kelas kk ON kk.kelas_id = km.kelas_id 
        AND kk.mahasiswa_id = km.mahasiswa_id 
        AND kk.pertemuan_id = p.id
      WHERE km.kelas_id = ?
      GROUP BY km.mahasiswa_id
    ''', [kelasId, kelasId]);
    
    Map<int, Map<String, dynamic>> kehadiranData = {};
    
    for (var row in result) {
      final mahasiswaId = row['mahasiswa_id'] as int;
      final totalPertemuan = row['total_pertemuan'] as int;
      final totalHadir = row['total_hadir'] as int? ?? 0;
      final totalTidakHadir = row['total_tidak_hadir'] as int? ?? 0;
      
      // Hitung persentase kehadiran
      double persentaseKehadiran = 0.0;
      if (totalPertemuan > 0) {
        persentaseKehadiran = (totalHadir / totalPertemuan) * 100;
      }
      
      kehadiranData[mahasiswaId] = {
        'total_pertemuan': totalPertemuan,
        'total_hadir': totalHadir,
        'total_tidak_hadir': totalTidakHadir,
        'persentase_kehadiran': persentaseKehadiran,
      };
    }
    
    return kehadiranData;
  }
  
  // Format presensi dengan data yang benar (tanpa persentase, sesuai KelasLaporanNilaiScreen)
  static String _formatPresensi(Map<String, dynamic>? kehadiranData) {
    if (kehadiranData == null) return '0/0';
    
    final totalHadir = kehadiranData['total_hadir'] ?? 0;
    final totalPertemuan = kehadiranData['total_pertemuan'] ?? 0;
    
    return '$totalHadir/$totalPertemuan';
  }

  static Future<File> generateRekapNilaiExcel({
    required String namaMataKuliah,
    required List<Map<String, dynamic>> kelasData,
  }) async {
    // Buat Excel workbook
    var excel = Excel.createExcel();
    
    // Hapus sheet default
    excel.delete('Sheet1');
    
    // Buat sheet untuk ringkasan
    var ringkasanSheet = excel['Ringkasan'];
    
    // Header ringkasan
    ringkasanSheet.cell(CellIndex.indexByString('A1')).value = TextCellValue('REKAP NILAI MATA KULIAH');
    ringkasanSheet.cell(CellIndex.indexByString('A2')).value = TextCellValue(namaMataKuliah);
    ringkasanSheet.cell(CellIndex.indexByString('A3')).value = TextCellValue('Tanggal: ${DateTime.now().toString().split(' ')[0]}');
    
    // Style header
    var headerStyle = CellStyle(
      bold: true,
      fontSize: 14,
    );
    ringkasanSheet.cell(CellIndex.indexByString('A1')).cellStyle = headerStyle;
    
    // Ringkasan per kelas
    int currentRow = 5;
    ringkasanSheet.cell(CellIndex.indexByString('A$currentRow')).value = TextCellValue('RINGKASAN PER KELAS');
    currentRow += 2;
    
    // Header tabel ringkasan
    var headers = ['Kelas', 'Total Mahasiswa', 'Lulus', 'Tidak Lulus', 'Persentase Lulus', 'Rata-rata Nilai'];
    for (int i = 0; i < headers.length; i++) {
      var cell = ringkasanSheet.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: currentRow - 1));
      cell.value = TextCellValue(headers[i]);
      cell.cellStyle = CellStyle(bold: true);
    }
    
    // Data ringkasan
    for (var data in kelasData) {
      var kelas = data['kelas'] as Map<String, dynamic>;
      var statistik = data['statistik'] as Map<String, dynamic>;
      
      ringkasanSheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: currentRow)).value = TextCellValue(kelas['nama'] ?? '');
      ringkasanSheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: currentRow)).value = IntCellValue(statistik['totalMahasiswa'] ?? 0);
      ringkasanSheet.cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: currentRow)).value = IntCellValue(statistik['lulus'] ?? 0);
      ringkasanSheet.cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: currentRow)).value = IntCellValue(statistik['tidakLulus'] ?? 0);
      ringkasanSheet.cell(CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: currentRow)).value = DoubleCellValue((statistik['persentaseLulus'] ?? 0.0).toDouble());
      ringkasanSheet.cell(CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: currentRow)).value = DoubleCellValue((statistik['avgAkhir'] ?? 0.0).toDouble());
      
      currentRow++;
    }
    
    // Buat sheet untuk setiap kelas
    for (var data in kelasData) {
      var kelas = data['kelas'] as Map<String, dynamic>;
      var nilaiList = data['nilaiList'] as List<Nilai>;
      var namaKelas = kelas['nama'] ?? 'Kelas';
      
      // Ambil bobot penilaian dan skala penilaian untuk kelas ini
      final databaseHelper = DatabaseHelper.instance;
      final bobotData = await databaseHelper.getBobotPenilaianByKelas(kelas['id']) ?? {
        'tugas': 5.0,
        'uts': 15.0,
        'uas': 20.0,
        'presensi': 10.0,
        'proses_kerja': 20.0,
        'hasil_kerja': 30.0,
        'skala_penilaian': 'ABCDE',
      };
      final skalaPenilaian = bobotData['skala_penilaian'] as String? ?? 'ABCDE';
      
      // Ambil data kehadiran yang benar untuk kelas ini
      final kehadiranData = await _getKehadiranDataByKelas(kelas['id']);
      
      // Ambil data rata-rata tugas biasa per mahasiswa untuk kelas ini
      final daftarRataRataTugasBiasaMahasiswa = await _getDaftarRataRataTugasBiasaPerMahasiswa(kelas['id']);
      
      // Ambil informasi lengkap kelas
      final kelasInfo = await databaseHelper.getKelasDetailInfo(kelas['id']);
      
      // Buat sheet untuk kelas ini
      var kelasSheet = excel[namaKelas];
      
      // Header kelas
      kelasSheet.cell(CellIndex.indexByString('A1')).value = TextCellValue('DAFTAR NILAI - $namaKelas');
      kelasSheet.cell(CellIndex.indexByString('A2')).value = TextCellValue(namaMataKuliah);
      
      int currentHeaderRow = 3;
      if (kelasInfo != null) {
        kelasSheet.cell(CellIndex.indexByString('A$currentHeaderRow')).value = TextCellValue('Mata Kuliah: ${kelasInfo['nama_mata_kuliah']} (${kelasInfo['kode_mata_kuliah']})');
        currentHeaderRow++;
        kelasSheet.cell(CellIndex.indexByString('A$currentHeaderRow')).value = TextCellValue('Semester: ${kelasInfo['nama_semester'] ?? '-'}');
        currentHeaderRow++;
        kelasSheet.cell(CellIndex.indexByString('A$currentHeaderRow')).value = TextCellValue('Angkatan: ${kelasInfo['tahun_angkatan'] ?? '-'}');
        currentHeaderRow++;
      }
      
      // Style header kelas
      kelasSheet.cell(CellIndex.indexByString('A1')).cellStyle = headerStyle;
      
      // Tambahkan keterangan formula tugas
      kelasSheet.cell(CellIndex.indexByString('A$currentHeaderRow')).value = TextCellValue('Catatan: Nilai Tugas = Rata-rata Tugas Biasa + Tugas Besar × 50%');
      kelasSheet.cell(CellIndex.indexByString('A$currentHeaderRow')).cellStyle = CellStyle(italic: true);
      currentHeaderRow++;
      
      // Header tabel nilai
      int headerRow = currentHeaderRow + 1;
      var nilaiHeaders = ['No', 'NIM', 'Nama Mahasiswa', 'TG', 'UTS', 'UAS', 'PK', 'HK', 'KHD', 'Nilai Akhir', 'Keterangan'];
      for (int i = 0; i < nilaiHeaders.length; i++) {
        var cell = kelasSheet.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: headerRow - 1));
        cell.value = TextCellValue(nilaiHeaders[i]);
        cell.cellStyle = CellStyle(bold: true);
      }
      
      // Data nilai mahasiswa
      int dataRow = headerRow + 1;
      
      if (nilaiList.isEmpty) {
        // Jika tidak ada data mahasiswa, tambahkan baris kosong dengan pesan
        kelasSheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: dataRow)).value = TextCellValue('Tidak ada data mahasiswa');
        dataRow++;
      } else {
        for (int i = 0; i < nilaiList.length; i++) {
          var nilai = nilaiList[i];
          
          kelasSheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: dataRow)).value = IntCellValue(i + 1);
          kelasSheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: dataRow)).value = TextCellValue(nilai.nim ?? '');
          kelasSheet.cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: dataRow)).value = TextCellValue(nilai.namaMahasiswa ?? '');
          
          // Hitung nilai TG menggunakan formula yang sama dengan PDF
          String nilaiTGFormatted = '-';
          double nilaiTGDouble = 0.0;
          
          // Cari data mahasiswa yang sesuai dari daftarRataRataTugasBiasaMahasiswa
          final mahasiswaData = daftarRataRataTugasBiasaMahasiswa.firstWhere(
            (data) => data['mahasiswa_id'] == nilai.mahasiswaId,
            orElse: () => <String, dynamic>{},
          );
          
          if (mahasiswaData.isNotEmpty &&
              mahasiswaData['rata_rata_tugas_biasa'] != null && 
              mahasiswaData['nilai_tugas_besar_setengah'] != null) {
            nilaiTGDouble = ((mahasiswaData['rata_rata_tugas_biasa'] as double) * 0.5) + 
                           (mahasiswaData['nilai_tugas_besar_setengah'] as double);
            
            if (skalaPenilaian == 'ABCDE') {
              nilaiTGFormatted = _konversiAngkaKeABCDE(nilaiTGDouble);
            } else {
              nilaiTGFormatted = nilaiTGDouble.toStringAsFixed(1);
            }
          }
          
          // Konversi nilai berdasarkan skala penilaian
          if (skalaPenilaian == 'ABCDE') {
            kelasSheet.cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: dataRow)).value = TextCellValue(nilaiTGFormatted);
            kelasSheet.cell(CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: dataRow)).value = TextCellValue(_konversiAngkaKeABCDE(nilai.uts));
            kelasSheet.cell(CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: dataRow)).value = TextCellValue(_konversiAngkaKeABCDE(nilai.uas));
            kelasSheet.cell(CellIndex.indexByColumnRow(columnIndex: 6, rowIndex: dataRow)).value = TextCellValue(_konversiAngkaKeABCDE(nilai.prosesKerja));
            kelasSheet.cell(CellIndex.indexByColumnRow(columnIndex: 7, rowIndex: dataRow)).value = TextCellValue(_konversiAngkaKeABCDE(nilai.hasilKerja));
            kelasSheet.cell(CellIndex.indexByColumnRow(columnIndex: 9, rowIndex: dataRow)).value = TextCellValue(_konversiAngkaKeABCDE(nilai.nilaiAkhir));
          } else {
            kelasSheet.cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: dataRow)).value = DoubleCellValue(nilaiTGDouble);
            kelasSheet.cell(CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: dataRow)).value = DoubleCellValue(nilai.uts);
            kelasSheet.cell(CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: dataRow)).value = DoubleCellValue(nilai.uas);
            kelasSheet.cell(CellIndex.indexByColumnRow(columnIndex: 6, rowIndex: dataRow)).value = DoubleCellValue(nilai.prosesKerja);
            kelasSheet.cell(CellIndex.indexByColumnRow(columnIndex: 7, rowIndex: dataRow)).value = DoubleCellValue(nilai.hasilKerja);
            kelasSheet.cell(CellIndex.indexByColumnRow(columnIndex: 9, rowIndex: dataRow)).value = DoubleCellValue(nilai.nilaiAkhir);
          }
          
          // Format presensi sebagai hadir/total (sesuai KelasLaporanNilaiScreen)
          final presensiFormat = _formatPresensi(kehadiranData[nilai.mahasiswaId]);
          kelasSheet.cell(CellIndex.indexByColumnRow(columnIndex: 8, rowIndex: dataRow)).value = TextCellValue(presensiFormat);
          
          // Keterangan lulus/tidak lulus
          String keterangan = nilai.nilaiAkhir >= 60 ? 'LULUS' : 'TIDAK LULUS';
          var keteranganCell = kelasSheet.cell(CellIndex.indexByColumnRow(columnIndex: 10, rowIndex: dataRow));
          keteranganCell.value = TextCellValue(keterangan);
          
          // Style untuk keterangan
          if (nilai.nilaiAkhir >= 60) {
            keteranganCell.cellStyle = CellStyle(fontColorHex: ExcelColor.green);
          } else {
            keteranganCell.cellStyle = CellStyle(fontColorHex: ExcelColor.red);
          }
          
          dataRow++;
        }
      }
      
      // Keterangan Singkatan
      dataRow += 2;
      kelasSheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: dataRow)).value = TextCellValue('KETERANGAN SINGKATAN');
      kelasSheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: dataRow)).cellStyle = CellStyle(bold: true);
      dataRow++;
      
      kelasSheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: dataRow)).value = TextCellValue('TG = Tugas, PK = Proses Kerja, HK = Hasil Kerja, KHD = Kehadiran');
      dataRow++;
      
      kelasSheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: dataRow)).value = TextCellValue('UTS = Ujian Tengah Semester, UAS = Ujian Akhir Semester');
      dataRow++;
      
      // Statistik di bawah tabel
      var statistik = data['statistik'] as Map<String, dynamic>;
      dataRow += 2;
      
      kelasSheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: dataRow)).value = TextCellValue('STATISTIK KELAS');
      kelasSheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: dataRow)).cellStyle = CellStyle(bold: true);
      dataRow++;
      
      kelasSheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: dataRow)).value = TextCellValue('Total Mahasiswa:');
      kelasSheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: dataRow)).value = IntCellValue(statistik['totalMahasiswa'] ?? 0);
      dataRow++;
      
      kelasSheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: dataRow)).value = TextCellValue('Lulus:');
      kelasSheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: dataRow)).value = IntCellValue(statistik['lulus'] ?? 0);
      dataRow++;
      
      kelasSheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: dataRow)).value = TextCellValue('Tidak Lulus:');
      kelasSheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: dataRow)).value = IntCellValue(statistik['tidakLulus'] ?? 0);
      dataRow++;
      
      kelasSheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: dataRow)).value = TextCellValue('Persentase Lulus:');
      kelasSheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: dataRow)).value = TextCellValue('${(statistik['persentaseLulus'] ?? 0.0).toStringAsFixed(1)}%');
      dataRow++;
      
      kelasSheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: dataRow)).value = TextCellValue('Rata-rata Nilai Akhir:');
      kelasSheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: dataRow)).value = DoubleCellValue((statistik['avgAkhir'] ?? 0.0).toDouble());
    }
    
    // Simpan file
    final directory = await getApplicationDocumentsDirectory();
    final fileName = 'Rekap_Nilai_${namaMataKuliah.replaceAll(' ', '_')}_${DateTime.now().millisecondsSinceEpoch}.xlsx';
    final file = File('${directory.path}/$fileName');
    
    var fileBytes = excel.save();
    if (fileBytes != null) {
      await file.writeAsBytes(fileBytes);
    } else {
      throw Exception('Gagal membuat file Excel: fileBytes is null');
    }
    
    return file;
  }
  
  static Future<void> shareExcel(File file) async {
    await Share.shareXFiles(
      [XFile(file.path)],
      text: 'Rekap Nilai Excel',
    );
  }
  
  // Ambil daftar nilai rata-rata tugas biasa per mahasiswa
  static Future<List<Map<String, dynamic>>> _getDaftarRataRataTugasBiasaPerMahasiswa(int kelasId) async {
    final databaseHelper = DatabaseHelper.instance;
    final db = await databaseHelper.database;
    
    try {
      // Query untuk mendapatkan rata-rata tugas biasa per mahasiswa
      final result = await db.rawQuery(
        '''
        SELECT 
          m.nama,
          m.nim,
          km.mahasiswa_id,
          AVG(CASE WHEN tk.kategori = 'Tugas Biasa' OR tk.kategori IS NULL THEN nt.nilai ELSE NULL END) as rata_rata_tugas_biasa,
          AVG(CASE WHEN tk.kategori = 'Tugas Besar' THEN nt.nilai ELSE NULL END) * 0.5 as nilai_tugas_besar_setengah
        FROM kelas_mahasiswa km
        INNER JOIN mahasiswa m ON km.mahasiswa_id = m.id
        LEFT JOIN nilai_tugas nt ON nt.mahasiswa_id = km.mahasiswa_id AND nt.kelas_id = km.kelas_id
        LEFT JOIN tugas_kelas tk ON nt.tugas_id = tk.id AND tk.kelas_id = km.kelas_id
        WHERE km.kelas_id = ?
        GROUP BY km.mahasiswa_id, m.nama, m.nim
        ORDER BY m.nama
        ''',
        [kelasId],
      );
      
      return result.map((row) => {
        'nama': row['nama'],
        'nim': row['nim'],
        'mahasiswa_id': row['mahasiswa_id'],
        'rata_rata_tugas_biasa': row['rata_rata_tugas_biasa'] != null 
            ? (row['rata_rata_tugas_biasa'] as num).toDouble() 
            : null,
        'nilai_tugas_besar_setengah': row['nilai_tugas_besar_setengah'] != null 
            ? (row['nilai_tugas_besar_setengah'] as num).toDouble() 
            : null,
      }).toList();
      
    } catch (e) {
      print('Error mengambil daftar rata-rata tugas biasa per mahasiswa: $e');
      return [];
    }
  }
}