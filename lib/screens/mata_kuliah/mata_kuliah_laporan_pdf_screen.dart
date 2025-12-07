import 'package:flutter/material.dart';
import '../../helpers/pdf_helper.dart';
import '../../helpers/excel_helper.dart';
import '../../helpers/database_helper.dart';
import '../../models/nilai.dart';
import 'dart:io';

class MataKuliahLaporanPdfScreen extends StatefulWidget {
  final int mataKuliahId;
  final String namaMataKuliah;

  const MataKuliahLaporanPdfScreen({
    super.key,
    required this.mataKuliahId,
    required this.namaMataKuliah,
  });

  @override
  State<MataKuliahLaporanPdfScreen> createState() => _MataKuliahLaporanPdfScreenState();
}

class _MataKuliahLaporanPdfScreenState extends State<MataKuliahLaporanPdfScreen> {
  bool _isGenerating = false;
  bool _isGeneratingExcel = false;
  List<Map<String, dynamic>> _kelasData = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadKelasData();
  }

  Future<void> _loadKelasData() async {
    setState(() => _isLoading = true);
    
    try {
      final db = await DatabaseHelper.instance.database;
      
      // Ambil semua kelas untuk mata kuliah ini
      final kelasResult = await db.rawQuery('''
        SELECT * FROM kelas 
        WHERE mata_kuliah_id = ?
        ORDER BY nama
      ''', [widget.mataKuliahId]);
      
      List<Map<String, dynamic>> kelasDataList = [];
      
      for (final kelas in kelasResult) {
        final kelasId = kelas['id'] as int;
        
        // Ambil data nilai untuk kelas ini
        final nilaiResult = await db.rawQuery('''
          SELECT n.*, m.nama as nama_mahasiswa, m.nim
          FROM nilai_kelas n
          INNER JOIN mahasiswa m ON n.mahasiswa_id = m.id
          WHERE n.kelas_id = ?
          ORDER BY m.nama
        ''', [kelasId]);
        
        List<Nilai> nilaiList = nilaiResult.map((row) {
          // Tambahkan mata_kuliah_id dari kelas
          var rowWithMataKuliahId = Map<String, dynamic>.from(row);
          rowWithMataKuliahId['mata_kuliah_id'] = kelas['mata_kuliah_id'];
          return Nilai.fromMap(rowWithMataKuliahId);
        }).toList();
        
        // Hitung statistik untuk kelas ini
        Map<String, dynamic> statistik = _hitungStatistikKelas(nilaiList);
        
        kelasDataList.add({
          'kelas': kelas,
          'nilaiList': nilaiList,
          'statistik': statistik,
        });
      }
      
      setState(() {
        _kelasData = kelasDataList;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error memuat data: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Map<String, dynamic> _hitungStatistikKelas(List<Nilai> nilaiList) {
    if (nilaiList.isEmpty) {
      return {
        'totalMahasiswa': 0,
        'lulus': 0,
        'tidakLulus': 0,
        'persentaseLulus': 0.0,
        'avgTugas': 0.0,
        'avgUts': 0.0,
        'avgUas': 0.0,
        'avgPresensi': 0.0,
        'avgAkhir': 0.0,
      };
    }
    
    int totalMahasiswa = nilaiList.length;
    int lulus = 0;
    double totalTugas = 0, totalUts = 0, totalUas = 0, totalPresensi = 0, totalAkhir = 0;
    
    for (final nilai in nilaiList) {
      if (nilai.nilaiAkhir >= 60) lulus++;
      totalTugas += nilai.tugas;
      totalUts += nilai.uts;
      totalUas += nilai.uas;
      totalPresensi += nilai.presensi;
      totalAkhir += nilai.nilaiAkhir;
    }
    
    return {
      'totalMahasiswa': totalMahasiswa,
      'lulus': lulus,
      'tidakLulus': totalMahasiswa - lulus,
      'persentaseLulus': totalMahasiswa > 0 ? (lulus / totalMahasiswa * 100) : 0.0,
      'avgTugas': totalMahasiswa > 0 ? totalTugas / totalMahasiswa : 0.0,
      'avgUts': totalMahasiswa > 0 ? totalUts / totalMahasiswa : 0.0,
      'avgUas': totalMahasiswa > 0 ? totalUas / totalMahasiswa : 0.0,
      'avgPresensi': totalMahasiswa > 0 ? totalPresensi / totalMahasiswa : 0.0,
      'avgAkhir': totalMahasiswa > 0 ? totalAkhir / totalMahasiswa : 0.0,
    };
  }

  Future<void> _generatePdf() async {
    if (_kelasData.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak ada data kelas untuk dibuat laporan'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    
    setState(() => _isGenerating = true);
    
    try {
      final file = await PdfHelper.generateLaporanNilaiMataKuliah(
        namaMataKuliah: widget.namaMataKuliah,
        kelasData: _kelasData,
      );
      
      setState(() => _isGenerating = false);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Laporan PDF berhasil dibuat'),
            backgroundColor: Colors.green,
          ),
        );
        
        // Bagikan file PDF
        await PdfHelper.sharePdf(file);
      }
    } catch (e) {
      setState(() => _isGenerating = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error membuat PDF: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _generateExcel() async {
    if (_kelasData.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak ada data kelas untuk dibuat laporan'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    
    setState(() => _isGeneratingExcel = true);
    
    try {
      final file = await ExcelHelper.generateRekapNilaiExcel(
        namaMataKuliah: widget.namaMataKuliah,
        kelasData: _kelasData,
      );
      
      setState(() => _isGeneratingExcel = false);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Laporan Excel berhasil dibuat'),
            backgroundColor: Colors.green,
          ),
        );
        
        // Bagikan file Excel
        await ExcelHelper.shareExcel(file);
      }
    } catch (e) {
      setState(() => _isGeneratingExcel = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error membuat Excel: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('Rekap Nilai Mata Kuliah'),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildContent(),
    );
  }

  Widget _buildContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Card
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.red.shade600,
                  Colors.red.shade400,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.red.withOpacity(0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.analytics,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Rekap Nilai',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              widget.namaMataKuliah,
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.white.withOpacity(0.9),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${_kelasData.length} Kelas',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Ringkasan Statistik
          if (_kelasData.isNotEmpty) ...[
            Text(
              'Ringkasan Statistik',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade800,
              ),
            ),
            const SizedBox(height: 16),
            
            _buildStatistikKeseluruhan(),
            
            const SizedBox(height: 24),
            
            Text(
              'Daftar Kelas (${_kelasData.length})',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade800,
              ),
            ),
            const SizedBox(height: 16),
            
            // Daftar Kelas
            ...List.generate(_kelasData.length, (index) {
              final data = _kelasData[index];
              final kelas = data['kelas'] as Map<String, dynamic>;
              final statistik = data['statistik'] as Map<String, dynamic>;
              
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.blue.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              Icons.class_outlined,
                              color: Colors.blue.shade600,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  kelas['nama'] ?? 'Nama Kelas',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                if (kelas['hari'] != null && kelas['jam_mulai'] != null)
                                  Text(
                                    '${kelas['hari']}, ${kelas['jam_mulai']} - ${kelas['jam_selesai']}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _buildMiniStat('Mahasiswa', '${statistik['totalMahasiswa']}', Colors.blue),
                          _buildMiniStat('Lulus', '${statistik['lulus']}', Colors.green),
                          _buildMiniStat('Rata-rata', '${(statistik['avgAkhir'] as double).toStringAsFixed(1)}', Colors.orange),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
            
            const SizedBox(height: 24),
          ],
          
          // Tombol Generate PDF dan Excel
          Row(
            children: [
              // Tombol PDF
              Expanded(
                child: ElevatedButton(
                  onPressed: (_isGenerating || _isGeneratingExcel) ? null : _generatePdf,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade600,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: _isGenerating
                      ? const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            ),
                            SizedBox(width: 8),
                            Text('PDF...'),
                          ],
                        )
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.picture_as_pdf, size: 20),
                            SizedBox(width: 6),
                            Text(
                              'PDF',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              
              const SizedBox(width: 12),
              
              // Tombol Excel
              Expanded(
                child: ElevatedButton(
                  onPressed: (_isGenerating || _isGeneratingExcel) ? null : _generateExcel,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade600,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: _isGeneratingExcel
                      ? const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            ),
                            SizedBox(width: 8),
                            Text('Excel...'),
                          ],
                        )
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.table_chart, size: 20),
                            SizedBox(width: 6),
                            Text(
                              'Excel',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          
          // Info
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.blue.shade200),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: Colors.blue.shade600,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Laporan akan berisi ringkasan statistik dan detail nilai untuk semua kelas dalam mata kuliah ini. Pilih PDF untuk laporan cetak atau Excel untuk analisis data.',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.blue.shade700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatistikKeseluruhan() {
    // Hitung statistik keseluruhan
    int totalMahasiswa = 0;
    int totalLulus = 0;
    double totalRataRata = 0;
    
    for (final data in _kelasData) {
      final statistik = data['statistik'] as Map<String, dynamic>;
      totalMahasiswa += statistik['totalMahasiswa'] as int;
      totalLulus += statistik['lulus'] as int;
      totalRataRata += (statistik['avgAkhir'] as double) * (statistik['totalMahasiswa'] as int);
    }
    
    final rataRataKeseluruhan = totalMahasiswa > 0 ? totalRataRata / totalMahasiswa : 0;
    final persentaseLulusKeseluruhan = totalMahasiswa > 0 ? (totalLulus / totalMahasiswa * 100) : 0;
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.blue.shade50,
            Colors.blue.shade100,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Statistik Keseluruhan',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.blue.shade800,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'Total Mahasiswa',
                  totalMahasiswa.toString(),
                  Icons.people,
                  Colors.blue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  'Lulus',
                  totalLulus.toString(),
                  Icons.check_circle,
                  Colors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'Persentase Lulus',
                  '${persentaseLulusKeseluruhan.toStringAsFixed(1)}%',
                  Icons.trending_up,
                  Colors.orange,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  'Rata-rata',
                  rataRataKeseluruhan.toStringAsFixed(1),
                  Icons.analytics,
                  Colors.purple,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: color,
            size: 24,
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStat(String title, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        margin: const EdgeInsets.only(right: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              title,
              style: TextStyle(
                fontSize: 10,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}