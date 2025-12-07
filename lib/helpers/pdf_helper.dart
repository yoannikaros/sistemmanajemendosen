import 'dart:io';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import 'database_helper.dart';
import '../models/bimbingan_skripsi.dart';
import '../models/revisi.dart';

class PdfHelper {
  // Membuat PDF laporan nilai kelas
  static Future<File> generateNilaiKelasPdf(
    int kelasId,
    String namaKelas,
    String namaDosen,
  ) async {
    // Inisialisasi dokumen PDF
    final pdf = pw.Document();
    
    // Ambil data nilai dari database
    final databaseHelper = DatabaseHelper.instance;
    final nilaiData = await databaseHelper.getMahasiswaByKelasWithNilai(kelasId);
    final bobotData = await databaseHelper.getBobotPenilaianByKelas(kelasId) ?? {
      'tugas': 5.0,
      'uts': 15.0,
      'uas': 20.0,
      'presensi': 10.0,
      'proses_kerja': 20.0,
      'hasil_kerja': 30.0,
      'skala_penilaian': 'ABCDE',
    };
    
    // Ambil data kehadiran yang benar untuk setiap mahasiswa
    final kehadiranData = await _getKehadiranDataByKelas(kelasId);
    
    // Ambil informasi lengkap kelas
    final kelasInfo = await databaseHelper.getKelasDetailInfo(kelasId);
    
    // Hitung rata-rata tugas biasa untuk kelas
    final rataRataTugasBiasa = await _hitungRataRataTugasBiasaKelas(kelasId);
    
    // Ambil daftar nilai rata-rata tugas biasa per mahasiswa
    final daftarRataRataTugasBiasaMahasiswa = await _getDaftarRataRataTugasBiasaPerMahasiswa(kelasId);
    
    // Dapatkan skala penilaian
    final skalaPenilaian = bobotData['skala_penilaian'] as String? ?? 'ABCDE';
    
    // Format tanggal untuk header
    final now = DateTime.now();
    final tanggal = DateFormat('dd MMMM yyyy', 'id_ID').format(now);
    
    // Buat header PDF
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        header: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('LAPORAN NILAI KELAS',
                  style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold, fontSize: 16)),
              pw.SizedBox(height: 5),
              if (kelasInfo != null) ...[
                pw.Text('Mata Kuliah: ${kelasInfo['nama_mata_kuliah']} (${kelasInfo['kode_mata_kuliah']})',
                    style: const pw.TextStyle(fontSize: 12)),
                pw.Text('Semester: ${kelasInfo['nama_semester'] ?? '-'}',
                    style: const pw.TextStyle(fontSize: 12)),
                pw.Text('Angkatan: ${kelasInfo['tahun_angkatan'] ?? '-'}',
                    style: const pw.TextStyle(fontSize: 12)),
              ],
              pw.Text('Kelas: $namaKelas',
                  style: const pw.TextStyle(fontSize: 12)),
              pw.Text('Dosen: $namaDosen',
                  style: const pw.TextStyle(fontSize: 12)),
              pw.Text('Tanggal: $tanggal',
                  style: const pw.TextStyle(fontSize: 12)),
              pw.SizedBox(height: 5),
              pw.Divider(),
              pw.SizedBox(height: 10),
            ],
          );
        },
        footer: (pw.Context context) {
          return pw.Container(
            alignment: pw.Alignment.centerRight,
            margin: const pw.EdgeInsets.only(top: 10),
            child: pw.Text('Halaman ${context.pageNumber} dari ${context.pagesCount}',
                style: const pw.TextStyle(fontSize: 10)),
          );
        },
        build: (pw.Context context) {
          return [
            pw.SizedBox(height: 10),
            
            // Informasi Bobot Nilai
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey200,
                border: pw.Border.all(color: PdfColors.grey400),
                borderRadius: pw.BorderRadius.circular(5),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('BOBOT PENILAIAN',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  pw.SizedBox(height: 5),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('Proses Kerja: ${bobotData['proses_kerja'] ?? 20.0}%'),
                      pw.Text('Hasil Kerja: ${bobotData['hasil_kerja'] ?? 30.0}%'),
                      pw.Text('Kehadiran: ${bobotData['presensi']}%'),
                    ],
                  ),
                  pw.SizedBox(height: 3),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('Tugas: ${bobotData['tugas']}%'),
                      pw.Text('UTS: ${bobotData['uts']}%'),
                      pw.Text('UAS: ${bobotData['uas']}%'),
                    ],
                  ),
                  pw.SizedBox(height: 5),
                  
             
                ],
              ),
            ),
            
            pw.SizedBox(height: 20),
            
            // Tabel Nilai
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.black),
              columnWidths: {
                0: const pw.FlexColumnWidth(0.8),
                1: const pw.FlexColumnWidth(2.5),
                2: const pw.FlexColumnWidth(1.2),
                3: const pw.FlexColumnWidth(0.8),
                4: const pw.FlexColumnWidth(0.8),
                5: const pw.FlexColumnWidth(0.8),
                6: const pw.FlexColumnWidth(0.8),
                7: const pw.FlexColumnWidth(0.8),
                8: const pw.FlexColumnWidth(0.8),
                9: const pw.FlexColumnWidth(1),
              },
              children: [
                // Baris Header
                pw.TableRow(
                  decoration: pw.BoxDecoration(
                    color: PdfColors.grey300,
                  ),
                  children: [
                    _buildTableCell('No', isHeader: true),
                    _buildTableCell('Nama Mahasiswa', isHeader: true),
                    _buildTableCell('NIM', isHeader: true),
                    _buildTableCell('TG', isHeader: true),
                    _buildTableCell('UTS', isHeader: true),
                    _buildTableCell('UAS', isHeader: true),
                    _buildTableCell('PK', isHeader: true),
                    _buildTableCell('HK', isHeader: true),
                    _buildTableCell('KHD', isHeader: true),
                    _buildTableCell('Nilai Akhir', isHeader: true),
                  ],
                ),
                
                // Data Mahasiswa dan Nilai
                for (int i = 0; i < nilaiData.length; i++)
                  pw.TableRow(
                    children: [
                      _buildTableCell('${i + 1}', alignment: pw.Alignment.center),
                      _buildTableCell(nilaiData[i]['nama'] ?? '-'),
                      _buildTableCell(nilaiData[i]['nim'] ?? '-', alignment: pw.Alignment.center),
                      _buildTableCell(
                        () {
                          // Cari data mahasiswa yang sesuai dari daftarRataRataTugasBiasaMahasiswa
                          final mahasiswaData = daftarRataRataTugasBiasaMahasiswa.firstWhere(
                            (data) => data['mahasiswa_id'] == nilaiData[i]['mahasiswa_id'],
                            orElse: () => <String, dynamic>{},
                          );
                          
                          // Hitung nilai TG menggunakan formula yang sama dengan kolom R + TB
                          if (mahasiswaData.isNotEmpty &&
                              mahasiswaData['rata_rata_tugas_biasa'] != null && 
                              mahasiswaData['nilai_tugas_besar_setengah'] != null) {
                            final nilaiTG = ((mahasiswaData['rata_rata_tugas_biasa'] as double) * 0.5) + 
                                           (mahasiswaData['nilai_tugas_besar_setengah'] as double);
                            
                            if (skalaPenilaian == 'ABCDE') {
                              return _konversiAngkaKeABCDE(nilaiTG);
                            } else {
                              return nilaiTG.toStringAsFixed(1);
                            }
                          } else {
                            return '-';
                          }
                        }(),
                        alignment: pw.Alignment.center
                      ),
                      _buildTableCell(
                        skalaPenilaian == 'ABCDE' 
                          ? _konversiAngkaKeABCDE(nilaiData[i]['uts']) 
                          : _formatNilai(nilaiData[i]['uts']), 
                        alignment: pw.Alignment.center
                      ),
                      _buildTableCell(
                        skalaPenilaian == 'ABCDE' 
                          ? _konversiAngkaKeABCDE(nilaiData[i]['uas']) 
                          : _formatNilai(nilaiData[i]['uas']), 
                        alignment: pw.Alignment.center
                      ),
                      _buildTableCell(
                        skalaPenilaian == 'ABCDE' 
                          ? _konversiAngkaKeABCDE(nilaiData[i]['proses_kerja']) 
                          : _formatNilai(nilaiData[i]['proses_kerja']), 
                        alignment: pw.Alignment.center
                      ),
                      _buildTableCell(
                        skalaPenilaian == 'ABCDE' 
                          ? _konversiAngkaKeABCDE(nilaiData[i]['hasil_kerja']) 
                          : _formatNilai(nilaiData[i]['hasil_kerja']), 
                        alignment: pw.Alignment.center
                      ),
                      _buildTableCell(
                        _formatPresensi(kehadiranData[nilaiData[i]['mahasiswa_id']]), 
                        alignment: pw.Alignment.center
                      ),
                      _buildTableCell(
                        _hitungNilaiAkhir(
                          nilaiData[i], 
                          kehadiranData[nilaiData[i]['mahasiswa_id']], 
                          bobotData,
                          skalaPenilaian,
                          daftarRataRataTugasBiasaMahasiswa
                        ), 
                        alignment: pw.Alignment.center
                      ),
                    ],
                  ),
              ],
            ),
            
            pw.SizedBox(height: 20),
            
            // Keterangan Singkatan
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey100,
                border: pw.Border.all(color: PdfColors.grey300),
                borderRadius: pw.BorderRadius.circular(5),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('KETERANGAN SINGKATAN',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
                  pw.SizedBox(height: 5),
                  pw.Text('TG = Tugas, PK = Proses Kerja, HK = Hasil Kerja, KHD = Kehadiran',
                      style: const pw.TextStyle(fontSize: 9)),
                  pw.Text('UTS = Ujian Tengah Semester, UAS = Ujian Akhir Semester',
                      style: const pw.TextStyle(fontSize: 9)),
                ],
              ),
            ),
            
            pw.SizedBox(height: 20),
            
            // Daftar Nilai Rata-rata Tugas Biasa per Mahasiswa
            // if (daftarRataRataTugasBiasaMahasiswa.isNotEmpty) ...[
            //   pw.Container(
            //     padding: const pw.EdgeInsets.all(10),
            //     decoration: pw.BoxDecoration(
            //       color: PdfColors.grey50,
            //       border: pw.Border.all(color: PdfColors.grey300),
            //       borderRadius: pw.BorderRadius.circular(5),
            //     ),
            //     child: pw.Column(
            //       crossAxisAlignment: pw.CrossAxisAlignment.start,
            //       children: [
            //         pw.Text('DAFTAR NILAI RATA-RATA TUGAS BIASA PER MAHASISWA',
            //             style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
            //         pw.SizedBox(height: 8),
            //         pw.Table(
            //            border: pw.TableBorder.all(color: PdfColors.grey400),
            //            columnWidths: {
            //              0: const pw.FlexColumnWidth(0.5),
            //              1: const pw.FlexColumnWidth(2.0),
            //              2: const pw.FlexColumnWidth(0.9),
            //              3: const pw.FlexColumnWidth(0.7),
            //              4: const pw.FlexColumnWidth(0.7),
            //              5: const pw.FlexColumnWidth(0.7),
            //            },
            //            children: [
            //              // Header tabel
            //              pw.TableRow(
            //                decoration: pw.BoxDecoration(color: PdfColors.grey200),
            //                children: [
            //                  _buildTableCell('No', isHeader: true, alignment: pw.Alignment.center),
            //                  _buildTableCell('Nama Mahasiswa', isHeader: true),
            //                  _buildTableCell('NIM', isHeader: true, alignment: pw.Alignment.center),
            //                  _buildTableCell('R × 0.5', isHeader: true, alignment: pw.Alignment.center),
            //                  _buildTableCell('TB × 0.5', isHeader: true, alignment: pw.Alignment.center),
            //                  _buildTableCell('R + TB', isHeader: true, alignment: pw.Alignment.center),
            //                ],
            //              ),
            //              // Data mahasiswa
            //              for (int i = 0; i < daftarRataRataTugasBiasaMahasiswa.length; i++)
            //                pw.TableRow(
            //                  children: [
            //                    _buildTableCell('${i + 1}', alignment: pw.Alignment.center),
            //                    _buildTableCell(daftarRataRataTugasBiasaMahasiswa[i]['nama'] ?? '-'),
            //                    _buildTableCell(daftarRataRataTugasBiasaMahasiswa[i]['nim'] ?? '-', alignment: pw.Alignment.center),
            //                    _buildTableCell(
            //                      daftarRataRataTugasBiasaMahasiswa[i]['rata_rata_tugas_biasa'] != null
            //                          ? ((daftarRataRataTugasBiasaMahasiswa[i]['rata_rata_tugas_biasa'] as double) * 0.5).toStringAsFixed(1)
            //                          : '-',
            //                      alignment: pw.Alignment.center,
            //                    ),
            //                    _buildTableCell(
            //                      daftarRataRataTugasBiasaMahasiswa[i]['nilai_tugas_besar_setengah'] != null
            //                          ? (daftarRataRataTugasBiasaMahasiswa[i]['nilai_tugas_besar_setengah'] as double).toStringAsFixed(1)
            //                          : '-',
            //                      alignment: pw.Alignment.center,
            //                    ),
            //                    _buildTableCell(
            //                      (daftarRataRataTugasBiasaMahasiswa[i]['rata_rata_tugas_biasa'] != null && 
            //                       daftarRataRataTugasBiasaMahasiswa[i]['nilai_tugas_besar_setengah'] != null)
            //                          ? (((daftarRataRataTugasBiasaMahasiswa[i]['rata_rata_tugas_biasa'] as double) * 0.5) + 
            //                             (daftarRataRataTugasBiasaMahasiswa[i]['nilai_tugas_besar_setengah'] as double)).toStringAsFixed(1)
            //                          : '-',
            //                      alignment: pw.Alignment.center,
            //                    ),
            //                  ],
            //                ),
            //            ],
            //          ),
            //       ],
            //     ),
            //   ),
            //   pw.SizedBox(height: 10),
            // ],
            
            // pw.SizedBox(height: 20),
            
            // Tanda tangan
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.end,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Text('Dosen Pengampu'),
                    pw.SizedBox(height: 50), // Ruang untuk tanda tangan
                    pw.Text(namaDosen),
                    pw.SizedBox(height: 5),
                    pw.Divider(thickness: 1),
                  ],
                ),
              ],
            ),
          ];
        },
      ),
    );

    // Simpan file ke temporary directory
    final output = await getTemporaryDirectory();
    final DateTime dateTime = DateTime.now();
    final String formattedDate = DateFormat('yyyyMMdd_HHmmss').format(dateTime);
    final String fileName = 'Nilai_${namaKelas.replaceAll(' ', '_')}_$formattedDate.pdf';
    final String filePath = '${output.path}/$fileName';
    final file = File(filePath);
    
    await file.writeAsBytes(await pdf.save());
    return file;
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
  
  // Helper untuk membuat cell pada tabel
  static pw.Widget _buildTableCell(String text, {bool isHeader = false, pw.Alignment alignment = pw.Alignment.centerLeft}) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(5),
      alignment: alignment,
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontWeight: isHeader ? pw.FontWeight.bold : null,
          fontSize: 10,
        ),
      ),
    );
  }
  
  // Format nilai untuk ditampilkan di PDF
  static String _formatNilai(dynamic nilai) {
    if (nilai == null) return '-';
    if (nilai is num) {
      return nilai.toStringAsFixed(1);
    }
    return nilai.toString();
  }
  
  // Format presensi dengan data yang benar (tanpa persentase, sesuai KelasLaporanNilaiScreen)
  static String _formatPresensi(Map<String, dynamic>? kehadiranData) {
    if (kehadiranData == null) return '0/0';
    
    final totalHadir = kehadiranData['total_hadir'] ?? 0;
    final totalPertemuan = kehadiranData['total_pertemuan'] ?? 0;
    
    return '$totalHadir/$totalPertemuan';
  }
  

  
  // Konversi angka ke ABCDE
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
  
  // Hitung nilai akhir dengan rumus yang benar
  static String _hitungNilaiAkhir(
    Map<String, dynamic> nilaiData,
    Map<String, dynamic>? kehadiranData,
    Map<String, dynamic> bobotData,
    String skalaPenilaian,
    List<Map<String, dynamic>> daftarRataRataTugasBiasaMahasiswa
  ) {
    // Cari data tugas yang benar untuk mahasiswa ini
    final mahasiswaData = daftarRataRataTugasBiasaMahasiswa.firstWhere(
      (data) => data['mahasiswa_id'] == nilaiData['mahasiswa_id'],
      orElse: () => <String, dynamic>{},
    );
    
    // Hitung nilai TG yang benar (rata-rata tugas biasa × 0.5 + tugas besar × 0.5)
    double nilaiTugas = 0.0;
    if (mahasiswaData.isNotEmpty &&
        mahasiswaData['rata_rata_tugas_biasa'] != null && 
        mahasiswaData['nilai_tugas_besar_setengah'] != null) {
      nilaiTugas = ((mahasiswaData['rata_rata_tugas_biasa'] as double) * 0.5) + 
                   (mahasiswaData['nilai_tugas_besar_setengah'] as double);
    }
    
    final uts = nilaiData['uts'] ?? 0.0;
    final uas = nilaiData['uas'] ?? 0.0;
    final prosesKerja = nilaiData['proses_kerja'] ?? 0.0;
    final hasilKerja = nilaiData['hasil_kerja'] ?? 0.0;
    final persentaseKehadiran = kehadiranData?['persentase_kehadiran'] ?? 0.0;
    
    // Konversi persentase kehadiran ke skala 0-100 untuk perhitungan
    final nilaiPresensi = persentaseKehadiran;
    
    // Hitung nilai akhir berdasarkan bobot
    final bobotTugas = bobotData['tugas'] ?? 5.0;
    final bobotUts = bobotData['uts'] ?? 15.0;
    final bobotUas = bobotData['uas'] ?? 20.0;
    final bobotPresensi = bobotData['presensi'] ?? 10.0;
    final bobotProsesKerja = bobotData['proses_kerja'] ?? 20.0;
    final bobotHasilKerja = bobotData['hasil_kerja'] ?? 30.0;
    
    final nilaiAkhir = (nilaiTugas * bobotTugas / 100) + 
                       (uts * bobotUts / 100) + 
                       (uas * bobotUas / 100) + 
                       (prosesKerja * bobotProsesKerja / 100) + 
                       (hasilKerja * bobotHasilKerja / 100) + 
                       (nilaiPresensi * bobotPresensi / 100);
    
    if (skalaPenilaian == 'ABCDE') {
      return _konversiAngkaKeABCDE(nilaiAkhir);
    } else {
      return nilaiAkhir.toStringAsFixed(1);
    }
  }
  
  // Membuat PDF laporan nilai mata kuliah (semua kelas)
  static Future<File> generateLaporanNilaiMataKuliah({
    required String namaMataKuliah,
    required List<Map<String, dynamic>> kelasData,
  }) async {
    final pdf = pw.Document();
    
    // Format tanggal untuk header
    final now = DateTime.now();
    final tanggal = DateFormat('dd MMMM yyyy', 'id_ID').format(now);
    
    // Halaman cover
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (pw.Context context) {
          return pw.Center(
            child: pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                pw.Text(
                  'LAPORAN NILAI MATA KULIAH',
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 24,
                  ),
                ),
                pw.SizedBox(height: 30),
                pw.Text(
                  namaMataKuliah,
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
                pw.SizedBox(height: 50),
                pw.Text(
                  'Tanggal: $tanggal',
                  style: const pw.TextStyle(fontSize: 14),
                ),
                pw.SizedBox(height: 20),
                pw.Text(
                  'Total Kelas: ${kelasData.length}',
                  style: const pw.TextStyle(fontSize: 14),
                ),
              ],
            ),
          );
        },
      ),
    );
    
    // Halaman ringkasan
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        header: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'RINGKASAN MATA KULIAH',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              pw.Text(
                namaMataKuliah,
                style: const pw.TextStyle(fontSize: 12),
              ),
              pw.SizedBox(height: 5),
              pw.Divider(),
              pw.SizedBox(height: 10),
            ],
          );
        },
        build: (pw.Context context) {
          // Hitung statistik keseluruhan
          int totalMahasiswa = 0;
          int totalLulus = 0;
          double totalRataRata = 0;
          
          for (final data in kelasData) {
            final statistik = data['statistik'] as Map<String, dynamic>;
            totalMahasiswa += statistik['totalMahasiswa'] as int;
            totalLulus += statistik['lulus'] as int;
            totalRataRata += (statistik['avgAkhir'] as double) * (statistik['totalMahasiswa'] as int);
          }
          
          final rataRataKeseluruhan = totalMahasiswa > 0 ? totalRataRata / totalMahasiswa : 0;
          final persentaseLulusKeseluruhan = totalMahasiswa > 0 ? (totalLulus / totalMahasiswa * 100) : 0;
          
          return [
            // Statistik keseluruhan
            pw.Container(
              padding: const pw.EdgeInsets.all(15),
              decoration: pw.BoxDecoration(
                color: PdfColors.blue50,
                border: pw.Border.all(color: PdfColors.blue200),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'STATISTIK KESELURUHAN',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  pw.SizedBox(height: 10),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('Total Mahasiswa: $totalMahasiswa'),
                      pw.Text('Total Lulus: $totalLulus'),
                    ],
                  ),
                  pw.SizedBox(height: 5),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('Persentase Lulus: ${persentaseLulusKeseluruhan.toStringAsFixed(1)}%'),
                      pw.Text('Rata-rata Keseluruhan: ${rataRataKeseluruhan.toStringAsFixed(1)}'),
                    ],
                  ),
                ],
              ),
            ),
            
            pw.SizedBox(height: 20),
            
            // Tabel ringkasan per kelas
            pw.Text(
              'RINGKASAN PER KELAS',
              style: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 14,
              ),
            ),
            pw.SizedBox(height: 10),
            
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.black),
              columnWidths: {
                0: const pw.FlexColumnWidth(1),
                1: const pw.FlexColumnWidth(3),
                2: const pw.FlexColumnWidth(1.5),
                3: const pw.FlexColumnWidth(1.5),
                4: const pw.FlexColumnWidth(1.5),
                5: const pw.FlexColumnWidth(1.5),
              },
              children: [
                // Header
                pw.TableRow(
                  decoration: pw.BoxDecoration(color: PdfColors.grey300),
                  children: [
                    _buildTableCell('No', isHeader: true),
                    _buildTableCell('Nama Kelas', isHeader: true),
                    _buildTableCell('Total Mhs', isHeader: true),
                    _buildTableCell('Lulus', isHeader: true),
                    _buildTableCell('% Lulus', isHeader: true),
                    _buildTableCell('Rata-rata', isHeader: true),
                  ],
                ),
                
                // Data per kelas
                for (int i = 0; i < kelasData.length; i++)
                  pw.TableRow(
                    children: [
                      _buildTableCell('${i + 1}', alignment: pw.Alignment.center),
                      _buildTableCell(kelasData[i]['kelas']['nama'] ?? '-'),
                      _buildTableCell(
                        '${kelasData[i]['statistik']['totalMahasiswa']}',
                        alignment: pw.Alignment.center,
                      ),
                      _buildTableCell(
                        '${kelasData[i]['statistik']['lulus']}',
                        alignment: pw.Alignment.center,
                      ),
                      _buildTableCell(
                        '${(kelasData[i]['statistik']['persentaseLulus'] as double).toStringAsFixed(1)}%',
                        alignment: pw.Alignment.center,
                      ),
                      _buildTableCell(
                        '${(kelasData[i]['statistik']['avgAkhir'] as double).toStringAsFixed(1)}',
                        alignment: pw.Alignment.center,
                      ),
                    ],
                  ),
              ],
            ),
          ];
        },
      ),
    );
    
    // Halaman detail per kelas
    for (int i = 0; i < kelasData.length; i++) {
      final data = kelasData[i];
      final kelas = data['kelas'] as Map<String, dynamic>;
      final nilaiList = data['nilaiList'] as List;
      final statistik = data['statistik'] as Map<String, dynamic>;
      
      // Ambil bobot penilaian dan skala penilaian untuk kelas ini
      final databaseHelper = DatabaseHelper.instance;
      final bobotData = await databaseHelper.getBobotPenilaianByKelas(kelas['id']) ?? {
        'tugas': 30.0,
        'uts': 25.0,
        'uas': 35.0,
        'presensi': 10.0,
        'skala_penilaian': 'ABCDE',
      };
      final skalaPenilaian = bobotData['skala_penilaian'] as String? ?? 'ABCDE';
      
      // Ambil data kehadiran yang benar untuk kelas ini
      final kehadiranData = await _getKehadiranDataByKelas(kelas['id']);
      
      // Ambil data rata-rata tugas biasa per mahasiswa untuk kelas ini
      final daftarRataRataTugasBiasaMahasiswa = await _getDaftarRataRataTugasBiasaPerMahasiswa(kelas['id']);
      
      // Pre-process presensi data untuk semua mahasiswa
      final Map<int, String> presensiFormatted = {};
      for (final nilai in nilaiList) {
        presensiFormatted[nilai.mahasiswaId] = _formatPresensi(kehadiranData[nilai.mahasiswaId]);
      }
      
      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(40),
          header: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'DETAIL KELAS ${i + 1}',
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                pw.Text(
                  'Nama Kelas: ${kelas['nama'] ?? '-'}',
                  style: const pw.TextStyle(fontSize: 12),
                ),
                if (kelas['hari'] != null && kelas['jam_mulai'] != null)
                  pw.Text(
                    'Jadwal: ${kelas['hari']}, ${kelas['jam_mulai']} - ${kelas['jam_selesai']}',
                    style: const pw.TextStyle(fontSize: 12),
                  ),
                if (kelas['ruang'] != null)
                  pw.Text(
                    'Ruang: ${kelas['ruang']}',
                    style: const pw.TextStyle(fontSize: 12),
                  ),
                pw.SizedBox(height: 5),
                pw.Divider(),
                pw.SizedBox(height: 10),
              ],
            );
          },
          build: (pw.Context context) {
            return [
              // Statistik kelas
              pw.Container(
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey100,
                  border: pw.Border.all(color: PdfColors.grey400),
                  borderRadius: pw.BorderRadius.circular(5),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'STATISTIK KELAS',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    ),
                    pw.SizedBox(height: 5),
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text('Total Mahasiswa: ${statistik['totalMahasiswa']}'),
                        pw.Text('Lulus: ${statistik['lulus']}'),
                        pw.Text('Tidak Lulus: ${statistik['tidakLulus']}'),
                      ],
                    ),
                    pw.SizedBox(height: 3),
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text('Persentase Lulus: ${(statistik['persentaseLulus'] as double).toStringAsFixed(1)}%'),
                        pw.Text('Rata-rata: ${(statistik['avgAkhir'] as double).toStringAsFixed(1)}'),
                      ],
                    ),
                  ],
                ),
              ),
              
              pw.SizedBox(height: 15),
              
              // Tabel nilai mahasiswa
              if (nilaiList.isNotEmpty) ...[
                pw.Text(
                  'DAFTAR NILAI MAHASISWA',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
                pw.SizedBox(height: 10),
                
                pw.Table(
                  border: pw.TableBorder.all(color: PdfColors.black),
                  columnWidths: {
                    0: const pw.FlexColumnWidth(0.6),
                    1: const pw.FlexColumnWidth(2.5),
                    2: const pw.FlexColumnWidth(1.2),
                    3: const pw.FlexColumnWidth(0.8),
                    4: const pw.FlexColumnWidth(0.8),
                    5: const pw.FlexColumnWidth(0.8),
                    6: const pw.FlexColumnWidth(0.8),
                    7: const pw.FlexColumnWidth(0.8),
                    8: const pw.FlexColumnWidth(0.8),
                    9: const pw.FlexColumnWidth(0.8),
                  },
                  children: [
                    // Header
                    pw.TableRow(
                      decoration: pw.BoxDecoration(color: PdfColors.grey300),
                      children: [
                        _buildTableCell('No', isHeader: true),
                        _buildTableCell('Nama', isHeader: true),
                        _buildTableCell('NIM', isHeader: true),
                        _buildTableCell('TG', isHeader: true),
                        _buildTableCell('UTS', isHeader: true),
                        _buildTableCell('UAS', isHeader: true),
                        _buildTableCell('PK', isHeader: true),
                        _buildTableCell('HK', isHeader: true),
                        _buildTableCell('KHD', isHeader: true),
                        _buildTableCell('Akhir', isHeader: true),
                      ],
                    ),
                    
                    // Data mahasiswa
                    for (int j = 0; j < nilaiList.length; j++)
                      pw.TableRow(
                        children: [
                          _buildTableCell('${j + 1}', alignment: pw.Alignment.center),
                          _buildTableCell(nilaiList[j].namaMahasiswa ?? '-'),
                          _buildTableCell(nilaiList[j].nim ?? '-', alignment: pw.Alignment.center),
                          _buildTableCell(
                            () {
                              // Cari data mahasiswa yang sesuai dari daftarRataRataTugasBiasaMahasiswa
                              final mahasiswaData = daftarRataRataTugasBiasaMahasiswa.firstWhere(
                                (data) => data['mahasiswa_id'] == nilaiList[j].mahasiswaId,
                                orElse: () => <String, dynamic>{},
                              );
                              
                              // Hitung nilai TG menggunakan formula yang sama dengan kolom R + TB
                              if (mahasiswaData.isNotEmpty &&
                                  mahasiswaData['rata_rata_tugas_biasa'] != null && 
                                  mahasiswaData['nilai_tugas_besar_setengah'] != null) {
                                final nilaiTG = ((mahasiswaData['rata_rata_tugas_biasa'] as double) * 0.5) + 
                                               (mahasiswaData['nilai_tugas_besar_setengah'] as double);
                                
                                if (skalaPenilaian == 'ABCDE') {
                                  return _konversiAngkaKeABCDE(nilaiTG);
                                } else {
                                  return nilaiTG.toStringAsFixed(1);
                                }
                              } else {
                                return '-';
                              }
                            }(),
                            alignment: pw.Alignment.center,
                          ),
                          _buildTableCell(
                            skalaPenilaian == 'ABCDE' 
                                ? _konversiAngkaKeABCDE(nilaiList[j].uts)
                                : nilaiList[j].uts.toStringAsFixed(1),
                            alignment: pw.Alignment.center,
                          ),
                          _buildTableCell(
                            skalaPenilaian == 'ABCDE' 
                                ? _konversiAngkaKeABCDE(nilaiList[j].uas)
                                : nilaiList[j].uas.toStringAsFixed(1),
                            alignment: pw.Alignment.center,
                          ),
                          _buildTableCell(
                            skalaPenilaian == 'ABCDE' 
                                ? _konversiAngkaKeABCDE(nilaiList[j].prosesKerja)
                                : nilaiList[j].prosesKerja.toStringAsFixed(1),
                            alignment: pw.Alignment.center,
                          ),
                          _buildTableCell(
                            skalaPenilaian == 'ABCDE' 
                                ? _konversiAngkaKeABCDE(nilaiList[j].hasilKerja)
                                : nilaiList[j].hasilKerja.toStringAsFixed(1),
                            alignment: pw.Alignment.center,
                          ),
                          _buildTableCell(
                            presensiFormatted[nilaiList[j].mahasiswaId] ?? '0/0',
                            alignment: pw.Alignment.center,
                          ),
                          _buildTableCell(
                            skalaPenilaian == 'ABCDE' 
                                ? _konversiAngkaKeABCDE(nilaiList[j].nilaiAkhir)
                                : nilaiList[j].nilaiAkhir.toStringAsFixed(1),
                            alignment: pw.Alignment.center,
                          ),
                        ],
                      ),
                  ],
                ),
              ] else
                pw.Text(
                  'Belum ada data nilai untuk kelas ini',
                  style: const pw.TextStyle(fontSize: 12),
                ),
            ];
          },
        ),
      );
    }
    
    // Simpan file
    final output = await getTemporaryDirectory();
    final DateTime dateTime = DateTime.now();
    final String formattedDate = DateFormat('yyyyMMdd_HHmmss').format(dateTime);
    final String fileName = 'Laporan_${namaMataKuliah.replaceAll(' ', '_')}_$formattedDate.pdf';
    final String filePath = '${output.path}/$fileName';
    final file = File(filePath);
    
    await file.writeAsBytes(await pdf.save());
    return file;
  }

  // Bagikan file PDF
  static Future<void> sharePdf(File file) async {
    await Share.shareXFiles(
      [XFile(file.path)],
      text: 'Laporan Nilai Kelas',
    );
  }

  // Hitung rata-rata tugas biasa untuk seluruh kelas
  static Future<double> _hitungRataRataTugasBiasaKelas(int kelasId) async {
    final databaseHelper = DatabaseHelper();
    
    try {
      // Query untuk mendapatkan semua nilai tugas biasa di kelas ini
      final result = await databaseHelper.database.then((db) => db.rawQuery(
        '''
        SELECT AVG(nt.nilai) as rata_rata
        FROM nilai_tugas nt
        INNER JOIN tugas_kelas tk ON nt.tugas_id = tk.id
        WHERE tk.kelas_id = ? AND (tk.kategori = 'Tugas Biasa' OR tk.kategori IS NULL)
        ''',
        [kelasId],
      ));
      
      if (result.isNotEmpty && result.first['rata_rata'] != null) {
        return (result.first['rata_rata'] as num).toDouble();
      }
      
      return 0.0;
    } catch (e) {
      print('Error menghitung rata-rata tugas biasa kelas: $e');
      return 0.0;
    }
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

  // Membuat PDF laporan bimbingan lengkap
  static Future<File> generateLaporanBimbinganPdf(
    BimbinganSkripsi bimbingan,
    List<LogBimbingan> logBimbingan,
    List<Revisi> revisiList,
  ) async {
    final pdf = pw.Document();
    final now = DateTime.now();
    final tanggal = DateFormat('dd MMMM yyyy', 'id_ID').format(now);

    // Ambil data log penyusunan jika tahapan adalah Penyusunan
    List<LogPenyusunanSkripsi> logPenyusunan = [];
    if (bimbingan.tahapan == 'Penyusunan') {
      try {
        final db = await DatabaseHelper.instance.database;
        final result = await db.query(
          'log_penyusunan_skripsi',
          where: 'bimbingan_skripsi_id = ?',
          whereArgs: [bimbingan.id],
          orderBy: 'tanggal DESC',
        );
        logPenyusunan = result.map((map) => LogPenyusunanSkripsi.fromMap(map)).toList();
      } catch (e) {
        print('Error loading log penyusunan: $e');
      }
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        header: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'LAPORAN BIMBINGAN SKRIPSI',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 18),
              ),
              pw.SizedBox(height: 10),
              pw.Divider(),
              pw.SizedBox(height: 10),
            ],
          );
        },
        footer: (pw.Context context) {
          return pw.Container(
            alignment: pw.Alignment.centerRight,
            margin: const pw.EdgeInsets.only(top: 10),
            child: pw.Text(
              'Halaman ${context.pageNumber} dari ${context.pagesCount}',
              style: const pw.TextStyle(fontSize: 10),
            ),
          );
        },
        build: (pw.Context context) {
          return [
            // Informasi Mahasiswa
            pw.Container(
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey100,
                border: pw.Border.all(color: PdfColors.grey400),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'INFORMASI MAHASISWA',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14),
                  ),
                  pw.SizedBox(height: 12),
                  pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Expanded(
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            _buildInfoRowPdf('Nama', bimbingan.namaMahasiswa ?? '-'),
                            _buildInfoRowPdf('NIM', bimbingan.nim ?? '-'),
                            _buildInfoRowPdf('Program Studi', bimbingan.prodiNama ?? '-'),
                            _buildInfoRowPdf('Angkatan', bimbingan.angkatanTahun?.toString() ?? '-'),
                          ],
                        ),
                      ),
                      pw.SizedBox(width: 20),
                      pw.Expanded(
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            _buildInfoRowPdf('Status', bimbingan.status),
                            _buildInfoRowPdf('Kategori', bimbingan.kategori),
                            _buildInfoRowPdf('Tahapan', bimbingan.tahapan),
                            _buildInfoRowPdf('Tanggal Dibuat', bimbingan.createdAt != null
            ? _formatDateSafely(bimbingan.createdAt!)
            : '-'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            
            pw.SizedBox(height: 20),
            
            // Judul Skripsi
            pw.Container(
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey400),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'JUDUL SKRIPSI',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14),
                  ),
                  pw.SizedBox(height: 8),
                  pw.Text(
                    bimbingan.judulSkripsi,
                    style: const pw.TextStyle(fontSize: 12, lineSpacing: 1.5),
                  ),
                ],
              ),
            ),
            
            pw.SizedBox(height: 20),
            
            // Progress Bimbingan (hanya untuk kategori Bimbingan dan bukan tahapan Penyusunan/Sidang)
            if (bimbingan.kategori == 'Bimbingan' && 
                bimbingan.tahapan != 'Penyusunan' && 
                bimbingan.tahapan != 'Sidang') ...[
              pw.Container(
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey400),
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'PROGRESS BIMBINGAN',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14),
                    ),
                    pw.SizedBox(height: 12),
                    pw.Row(
                      children: [
                        pw.Text('Pertemuan: ${bimbingan.progressText}'),
                        pw.SizedBox(width: 20),
                        pw.Text('Progress: ${(bimbingan.progressRatio * 100).round()}%'),
                      ],
                    ),
                    pw.SizedBox(height: 8),
                    pw.Container(
                      height: 10,
                      decoration: pw.BoxDecoration(
                        color: PdfColors.grey300,
                        borderRadius: pw.BorderRadius.circular(5),
                      ),
                      child: pw.Stack(
                        children: [
                          pw.Positioned.fill(
                            child: pw.Container(
                              decoration: pw.BoxDecoration(
                                color: PdfColors.grey300,
                                borderRadius: pw.BorderRadius.circular(5),
                              ),
                            ),
                          ),
                          pw.Positioned(
                            left: 0,
                            top: 0,
                            bottom: 0,
                            right: 200 * (1 - bimbingan.progressRatio), // Calculate right position based on progress
                            child: pw.Container(
                              decoration: pw.BoxDecoration(
                                color: bimbingan.progressRatio >= 1.0 ? PdfColors.green : PdfColors.blue,
                                borderRadius: pw.BorderRadius.circular(5),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (bimbingan.lastBimbinganDate != null) ...[
                      pw.SizedBox(height: 8),
                      pw.Text(
                        'Bimbingan Terakhir: ${_formatDateSafely(bimbingan.lastBimbinganDate!)}',
                        style: const pw.TextStyle(fontSize: 10),
                      ),
                    ],
                  ],
                ),
              ),
              pw.SizedBox(height: 20),
            ],
            
            // Log Bimbingan (hanya untuk kategori Bimbingan dan bukan tahapan Penyusunan)
            if (bimbingan.kategori == 'Bimbingan' && bimbingan.tahapan != 'Penyusunan') ...[
              pw.Text(
                'LOG BIMBINGAN',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14),
              ),
              pw.SizedBox(height: 10),
              if (logBimbingan.isEmpty)
                pw.Container(
                  padding: const pw.EdgeInsets.all(20),
                  child: pw.Center(
                    child: pw.Text(
                      'Belum ada log bimbingan',
                      style: pw.TextStyle(color: PdfColors.grey600),
                    ),
                  ),
                )
              else
                ...logBimbingan.map((log) => pw.Container(
                  margin: const pw.EdgeInsets.only(bottom: 12),
                  padding: const pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey300),
                    borderRadius: pw.BorderRadius.circular(6),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(
                            'Pertemuan ${logBimbingan.indexOf(log) + 1}',
                            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                          ),
                          pw.Text(
                            _formatDateSafely(log.tanggal),
                            style: const pw.TextStyle(fontSize: 10),
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 6),
                      pw.Text(
                        log.catatan,
                        style: const pw.TextStyle(fontSize: 11, lineSpacing: 1.3),
                      ),
                      if (log.dokumenPath != null) ...[
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Dokumen: ${log.dokumenPath}',
                          style: pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
                        ),
                      ],
                    ],
                  ),
                )),
              pw.SizedBox(height: 20),
            ],
            
            // Log Penyusunan (hanya untuk tahapan Penyusunan)
            if (bimbingan.tahapan == 'Penyusunan' && bimbingan.kategori == 'Bimbingan') ...[
              pw.Text(
                'LOG PENYUSUNAN SKRIPSI',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14),
              ),
              pw.SizedBox(height: 10),
              if (logPenyusunan.isEmpty)
                pw.Container(
                  padding: const pw.EdgeInsets.all(20),
                  child: pw.Center(
                    child: pw.Text(
                      'Belum ada log penyusunan',
                      style: pw.TextStyle(color: PdfColors.grey600),
                    ),
                  ),
                )
              else
                ...logPenyusunan.map((log) => pw.Container(
                  margin: const pw.EdgeInsets.only(bottom: 12),
                  padding: const pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey300),
                    borderRadius: pw.BorderRadius.circular(6),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(
                            '${log.bab} (${log.progress}%)',
                            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                          ),
                          pw.Text(
                            _formatDateSafely(log.tanggal),
                            style: const pw.TextStyle(fontSize: 10),
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 4),
                      pw.Row(
                        children: [
                          pw.Container(
                            padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: pw.BoxDecoration(
                              color: log.status == 'Approved' ? PdfColors.green100 : 
                                     log.status == 'Rejected' ? PdfColors.red100 : PdfColors.orange100,
                              borderRadius: pw.BorderRadius.circular(4),
                            ),
                            child: pw.Text(
                              log.status,
                              style: pw.TextStyle(
                                fontSize: 9,
                                color: log.status == 'Approved' ? PdfColors.green800 : 
                                       log.status == 'Rejected' ? PdfColors.red800 : PdfColors.orange800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 6),
                      pw.Text(
                        log.catatan,
                        style: const pw.TextStyle(fontSize: 11, lineSpacing: 1.3),
                      ),
                      if (log.revisi != null && log.revisi!.isNotEmpty) ...[
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Revisi: ${log.revisi}',
                          style: pw.TextStyle(fontSize: 10, color: PdfColors.red600),
                        ),
                      ],
                      if (log.filePath != null) ...[
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'File: ${log.filePath}',
                          style: pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
                        ),
                      ],
                    ],
                  ),
                )),
              pw.SizedBox(height: 20),
            ],
            
            // Daftar Revisi
            if (revisiList.isNotEmpty) ...[
              pw.Text(
                'DAFTAR REVISI',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14),
              ),
              pw.SizedBox(height: 10),
              ...revisiList.map((revisi) => pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 8),
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey300),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          'Revisi Bab ${revisi.bab}',
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11),
                        ),
                        pw.Text(
                          _formatDateSafely(revisi.tanggalMulai.toIso8601String()),
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 4),
                    pw.Row(
                      children: [
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: pw.BoxDecoration(
                            color: revisi.isSudahRevisi ? PdfColors.green100 : PdfColors.orange100,
                            borderRadius: pw.BorderRadius.circular(4),
                          ),
                          child: pw.Text(
                            revisi.isSudahRevisi ? 'Selesai' : 'Belum Selesai',
                            style: pw.TextStyle(
                              fontSize: 8,
                              color: revisi.isSudahRevisi ? PdfColors.green800 : PdfColors.orange800,
                            ),
                          ),
                        ),
                        if (revisi.tahapan != null && revisi.tahapan!.isNotEmpty) ...[
                          pw.SizedBox(width: 8),
                          pw.Container(
                            padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: pw.BoxDecoration(
                              color: PdfColors.blue100,
                              borderRadius: pw.BorderRadius.circular(4),
                            ),
                            child: pw.Text(
                              revisi.tahapan!,
                              style: pw.TextStyle(
                                fontSize: 8,
                                color: PdfColors.blue800,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      revisi.deskripsiRevisi,
                      style: const pw.TextStyle(fontSize: 10, lineSpacing: 1.3),
                    ),
                  ],
                ),
              )),
              pw.SizedBox(height: 20),
            ],
            
            // Informasi Tanggal Penting
            if (bimbingan.tanggalSeminar != null || bimbingan.tanggalSidang != null) ...[
              pw.Container(
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  color: PdfColors.blue50,
                  border: pw.Border.all(color: PdfColors.blue200),
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'JADWAL PENTING',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14),
                    ),
                    pw.SizedBox(height: 8),
                    if (bimbingan.tanggalSeminar != null)
                      _buildInfoRowPdf('Tanggal Seminar', 
                          _formatDateSafely(bimbingan.tanggalSeminar!)),
                    if (bimbingan.tanggalSidang != null)
                      _buildInfoRowPdf('Tanggal Sidang', 
                          _formatDateSafely(bimbingan.tanggalSidang!)),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),
            ],
            
            // Footer dengan tanda tangan
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Text('Mengetahui,'),
                    pw.Text('Dosen Pembimbing'),
                    pw.SizedBox(height: 50),
                    pw.Container(
                      width: 150,
                      height: 1,
                      color: PdfColors.black,
                    ),
                    pw.SizedBox(height: 5),
                    pw.Text('Nama Dosen', style: const pw.TextStyle(fontSize: 10)),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Text('Dibuat pada: $tanggal'),
                    pw.Text('Mahasiswa'),
                    pw.SizedBox(height: 50),
                    pw.Container(
                      width: 150,
                      height: 1,
                      color: PdfColors.black,
                    ),
                    pw.SizedBox(height: 5),
                    pw.Text(bimbingan.namaMahasiswa ?? '', style: const pw.TextStyle(fontSize: 10)),
                  ],
                ),
              ],
            ),
          ];
        },
      ),
    );

    // Simpan file ke temporary directory
    final output = await getTemporaryDirectory();
    final DateTime dateTime = DateTime.now();
    final String formattedDate = DateFormat('yyyyMMdd_HHmmss').format(dateTime);
    final String fileName = 'Laporan_Bimbingan_${bimbingan.namaMahasiswa?.replaceAll(' ', '_') ?? 'Unknown'}_$formattedDate.pdf';
    final String filePath = '${output.path}/$fileName';
    final file = File(filePath);
    
    await file.writeAsBytes(await pdf.save());
    return file;
  }

  // Helper method untuk membuat baris informasi dalam PDF
  static pw.Widget _buildInfoRowPdf(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 4),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 100,
            child: pw.Text(
              '$label:',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value,
              style: const pw.TextStyle(fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  // Helper method untuk format tanggal dengan aman
  static String _formatDateSafely(String? dateString) {
    if (dateString == null || dateString.isEmpty) {
      return '-';
    }
    try {
      final date = DateTime.parse(dateString);
      return DateFormat('dd MMM yyyy').format(date);
    } catch (e) {
      return dateString; // Return original string if parsing fails
    }
  }
}