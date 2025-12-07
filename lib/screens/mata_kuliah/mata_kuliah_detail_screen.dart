import 'dart:io';
import 'package:flutter/material.dart';
import '../../helpers/database_helper.dart';
import '../../models/mata_kuliah.dart';
import 'mata_kuliah_form_screen.dart';
import 'mahasiswa_mata_kuliah_screen.dart';
import 'pertemuan_list_screen.dart';
import 'nilai_input_screen.dart';
import 'nilai_rekap_screen.dart';
import 'tugas_list_screen.dart';
import 'presensi_list_screen.dart';
import 'kelas_list_screen.dart';
import 'mata_kuliah_laporan_pdf_screen.dart';
import 'kelas_detail_screen.dart';

class MataKuliahDetailScreen extends StatefulWidget {
  final int mataKuliahId;

  const MataKuliahDetailScreen({super.key, required this.mataKuliahId});

  @override
  State<MataKuliahDetailScreen> createState() => _MataKuliahDetailScreenState();
}

class _MataKuliahDetailScreenState extends State<MataKuliahDetailScreen> {
  MataKuliah? _mataKuliah;
  Map<String, int> _stats = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMataKuliah();
  }

  Future<void> _loadMataKuliah() async {
    setState(() => _isLoading = true);
    
    final db = await DatabaseHelper.instance.database;
    
    // Load mata kuliah data
    final result = await db.rawQuery('''
      SELECT mk.*, p.nama as prodi_nama, a.tahun as angkatan_tahun, s.nama as semester_nama
      FROM mata_kuliah mk
      LEFT JOIN prodi p ON mk.prodi_id = p.id
      LEFT JOIN angkatan a ON mk.angkatan_id = a.id
      LEFT JOIN semester s ON mk.semester_id = s.id
      WHERE mk.id = ?
    ''', [widget.mataKuliahId]);

    // Load statistics
    final mahasiswaCount = await db.rawQuery('''
      SELECT COUNT(*) as count FROM mata_kuliah_mahasiswa
      WHERE mata_kuliah_id = ?
    ''', [widget.mataKuliahId]);

    final pertemuanCount = await db.rawQuery('''
      SELECT COUNT(*) as count FROM pertemuan
      WHERE mata_kuliah_id = ?
    ''', [widget.mataKuliahId]);

    final tugasCount = await db.rawQuery('''
      SELECT COUNT(*) as count FROM tugas
      WHERE mata_kuliah_id = ?
    ''', [widget.mataKuliahId]);

    final nilaiCount = await db.rawQuery('''
      SELECT COUNT(*) as count FROM nilai
      WHERE mata_kuliah_id = ?
    ''', [widget.mataKuliahId]);

    if (result.isNotEmpty) {
      setState(() {
        _mataKuliah = MataKuliah.fromMap(result.first);
        _stats = {
          'mahasiswa': mahasiswaCount.first['count'] as int,
          'pertemuan': pertemuanCount.first['count'] as int,
          'tugas': tugasCount.first['count'] as int,
          'nilai': nilaiCount.first['count'] as int,
        };
        _isLoading = false;
      });
    }
  }

  Widget _buildPlaceholderImage() {
    return Container(
      width: double.infinity,
      color: Colors.grey.shade200,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.photo_camera_outlined,
            size: 40,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 8),
          Text(
            'Tidak ada foto',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade500,
            ),
          ),
        ],
      ),
    );
  }

  Future<List<Map<String, dynamic>>> _loadKelasWithJadwal() async {
    final kelasList = await DatabaseHelper.instance.getKelasByMataKuliah(widget.mataKuliahId);
    
    // Load jadwal for each kelas
    for (var kelas in kelasList) {
      final jadwalList = await DatabaseHelper.instance.getJadwalKelas(kelas['id']);
      kelas['jadwal_list'] = jadwalList;
    }
    
    return kelasList;
  }

  Widget _buildJadwalInfo(Map<String, dynamic> kelas) {
    final jadwalList = kelas['jadwal_list'] as List<Map<String, dynamic>>? ?? [];
    
    if (jadwalList.isEmpty) {
      return Text(
        'Belum ada jadwal',
        style: TextStyle(
          fontSize: 13,
          color: Colors.grey.shade600,
        ),
      );
    }
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: jadwalList.take(2).map((jadwal) {
        return Text(
          '${jadwal['hari']}, ${jadwal['jam_mulai']} - ${jadwal['jam_selesai']}',
          style: TextStyle(
            fontSize: 13,
            color: Colors.grey.shade600,
          ),
        );
      }).toList() +
      (jadwalList.length > 2 ? [
        Text(
          '+${jadwalList.length - 2} jadwal lainnya',
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade500,
            fontStyle: FontStyle.italic,
          ),
        )
      ] : []),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(_mataKuliah?.nama ?? 'Detail Mata Kuliah'),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        actions: [
          if (_mataKuliah != null)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => MataKuliahFormScreen(
                      mataKuliah: _mataKuliah,
                    ),
                  ),
                );
                if (result == true) {
                  _loadMataKuliah();
                }
              },
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _mataKuliah == null
              ? const Center(child: Text('Mata kuliah tidak ditemukan'))
              : _buildContent(),
    );
  }

  Widget _buildContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Card with gradient
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.blue.shade600,
                  Colors.blue.shade400,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.blue.withOpacity(0.3),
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
                          Icons.school,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _mataKuliah!.nama,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _mataKuliah!.kode ?? '-',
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
                      '${_mataKuliah!.sks ?? 0} SKS',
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

        //   // Statistics Grid
        //   Column(
        //     children: [
        //       Row(
        //         children: [
        //           Expanded(
        //             child: _buildModernStatCard(
        //               'Mahasiswa',
        //               _stats['mahasiswa'] ?? 0,
        //               Icons.people_outline,
        //               Colors.blue.shade600,
        //             ),
        //           ),
        //           const SizedBox(width: 16),
        //           Expanded(
        //             child: _buildModernStatCard(
        //               'Pertemuan',
        //               _stats['pertemuan'] ?? 0,
        //               Icons.calendar_today_outlined,
        //               Colors.green.shade600,
        //             ),
        //           ),
        //         ],
        //       ),
        //       const SizedBox(height: 16),
        //       Row(
        //         children: [
        //           Expanded(
        //             child: _buildModernStatCard(
        //               'Tugas',
        //               _stats['tugas'] ?? 0,
        //               Icons.assignment_outlined,
        //               Colors.orange.shade600,
        //             ),
        //           ),
        //           const SizedBox(width: 16),
        //           Expanded(
        //             child: _buildModernStatCard(
        //               'Nilai',
        //               _stats['nilai'] ?? 0,
        //               Icons.grade_outlined,
        //               Colors.purple.shade600,
        //             ),
        //           ),
        //         ],
        //       ),
        //     ],
        // ),
        // const SizedBox(height: 24),
        
        // Daftar Kelas Modern
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _loadKelasWithJadwal(),
          builder: (context, snapshot) {
            if (snapshot.hasData && snapshot.data!.isNotEmpty) {
              final kelasList = snapshot.data!;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Daftar Kelas',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey.shade800,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: kelasList.length,
                    itemBuilder: (context, index) {
                      final kelas = kelasList[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.withOpacity(0.1),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => KelasDetailScreen(
                                    kelasId: kelas['id'],
                                    namaKelas: kelas['nama'] ?? 'Nama Kelas',
                                    mataKuliahId: widget.mataKuliahId,
                                  ),
                                ),
                              );
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                children: [
                                  // Icon kelas
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: Colors.blue.shade50,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      Icons.class_outlined,
                                      color: Colors.blue.shade600,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  // Info kelas
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          kelas['nama'] ?? 'Nama Kelas',
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.black87,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        _buildJadwalInfo(kelas),
                                        if (kelas['ruang'] != null)
                                          Text(
                                            'Ruang: ${kelas['ruang']}',
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: Colors.grey.shade600,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  // Jumlah mahasiswa dan arrow
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.people_outline,
                                            size: 16,
                                            color: Colors.grey.shade600,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            '${kelas['jumlah_mahasiswa'] ?? 0}',
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: Colors.grey.shade600,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Icon(
                                        Icons.arrow_forward_ios,
                                        size: 14,
                                        color: Colors.grey.shade400,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                ],
              );
            }
            return const SizedBox.shrink();
          },
        ),
        
        // Menu Actions with modern design
          Text(
            'Menu Aksi',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade800,
            ),
          ),
          const SizedBox(height: 16),
          
          _buildModernMenuItem(
            title: 'Pertemuan',
            subtitle: '${_stats['pertemuan']} pertemuan',
            icon: Icons.calendar_today_outlined,
            color: Colors.green.shade600,
            onTap: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => PertemuanListScreen(
                    mataKuliahId: widget.mataKuliahId,
                    namaMataKuliah: _mataKuliah!.nama,
                  ),
                ),
              );
              if (result == true) {
                _loadMataKuliah();
              }
            },
          ),
          
          const SizedBox(height: 12),
          
          _buildModernMenuItem(
            title: 'Kelas',
            subtitle: 'Kelola kelas dalam mata kuliah',
            icon: Icons.class_outlined,
            color: Colors.teal.shade600,
            onTap: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => KelasListScreen(
                    mataKuliahId: widget.mataKuliahId,
                    namaMataKuliah: _mataKuliah!.nama,
                  ),
                ),
              );
              if (result == true) {
                _loadMataKuliah();
              }
            },
          ),
          
          const SizedBox(height: 12),
          
          // _buildModernMenuItem(
          //   title: 'Rekap Nilai',
          //   subtitle: 'Lihat statistik dan analisis nilai',
          //   icon: Icons.analytics_outlined,
          //   color: Colors.purple.shade600,
          //   onTap: () {
          //     Navigator.push(
          //       context,
          //       MaterialPageRoute(
          //         builder: (context) => NilaiRekapScreen(
          //           mataKuliahId: widget.mataKuliahId,
          //           namaMataKuliah: _mataKuliah!.nama,
          //         ),
          //       ),
          //     );
          //   },
          // ),
          
          // const SizedBox(height: 12),
          
          _buildModernMenuItem(
            title: 'Export Data',
            subtitle: 'Export rekap nilai dalam format PDF atau Excel',
            icon: Icons.file_download_outlined,
            color: Colors.red.shade600,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => MataKuliahLaporanPdfScreen(
                    mataKuliahId: widget.mataKuliahId,
                    namaMataKuliah: _mataKuliah!.nama,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildModernStatCard(String title, int count, IconData icon, Color color) {
    return Container(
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
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                color: color,
                size: 20,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              count.toString(),
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModernMenuItem({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Container(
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
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    icon,
                    color: color,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios,
                  color: Colors.grey.shade400,
                  size: 16,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}