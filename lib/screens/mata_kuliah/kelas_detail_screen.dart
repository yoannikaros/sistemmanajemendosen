import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../helpers/database_helper.dart';
import 'kelas_mahasiswa_screen.dart';
import 'kelas_presensi_screen.dart';
import 'kelas_tugas_screen.dart';
import 'kelas_nilai_screen.dart';
import 'kelas_nilai_ujian_screen.dart';
import 'kelas_nilai_proses_hasil_screen.dart';
import 'kelas_bobot_penilaian_screen.dart';
import 'kelas_laporan_nilai_screen.dart';
import 'kelas_dokumentasi_screen.dart';

class KelasDetailScreen extends StatefulWidget {
  final int kelasId;
  final String namaKelas;
  final int mataKuliahId;

  const KelasDetailScreen({
    super.key,
    required this.kelasId,
    required this.namaKelas,
    required this.mataKuliahId,
  });

  @override
  State<KelasDetailScreen> createState() => _KelasDetailScreenState();
}

class _KelasDetailScreenState extends State<KelasDetailScreen> {
  Map<String, int> _stats = {};
  List<Map<String, dynamic>> _pertemuanList = [];
  bool _isLoading = true;
  int? _selectedPertemuanId;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    setState(() => _isLoading = true);
    
    try {
      final db = await DatabaseHelper.instance.database;
      
      // Load pertemuan list
      final pertemuanData = await DatabaseHelper.instance.getPertemuanByMataKuliah(widget.mataKuliahId);
      
      // Load statistics
      final mahasiswaCount = await db.rawQuery('''
        SELECT COUNT(*) as count FROM kelas_mahasiswa
        WHERE kelas_id = ?
      ''', [widget.kelasId]);

      final tugasCount = await db.rawQuery('''
        SELECT COUNT(*) as count FROM tugas_kelas
        WHERE kelas_id = ?
      ''', [widget.kelasId]);

      // Coba ambil statistik presensi, jika error gunakan nilai default
      Map<String, dynamic> presensiStats;
      try {
        presensiStats = await DatabaseHelper.instance.getPresensiStatsKelas(widget.kelasId);
      } catch (e) {
        // Jika error, gunakan nilai default
        presensiStats = {
          'total_pertemuan': 0,
          'total_kehadiran': 0,
          'hadir': 0,
          'izin': 0,
          'sakit': 0,
          'alpha': 0,
        };
      }

      if (mounted) {
        setState(() {
          _pertemuanList = pertemuanData;
          _stats = {
            'mahasiswa': mahasiswaCount.first['count'] as int,
            'tugas': tugasCount.first['count'] as int,
            'pertemuan': presensiStats['total_pertemuan'] as int? ?? 0,
            'kehadiran': presensiStats['total_kehadiran'] as int? ?? 0,
            'hadir': presensiStats['hadir'] as int? ?? 0,
            'izin': presensiStats['izin'] as int? ?? 0,
            'sakit': presensiStats['sakit'] as int? ?? 0,
            'alpha': presensiStats['alpha'] as int? ?? 0,
          };
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _stats = {
            'mahasiswa': 0,
            'tugas': 0,
            'pertemuan': 0,
            'kehadiran': 0,
            'hadir': 0,
            'izin': 0,
            'sakit': 0,
            'alpha': 0,
          };
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Terjadi kesalahan: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(widget.namaKelas),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadStats,
            tooltip: 'Refresh data',
          ),
        ],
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
          // Header Statistics Cards
          _buildStatisticsGrid(),
          
          const SizedBox(height: 24),
          
          // Attendance Statistics
          _buildAttendanceCard(),
          
          const SizedBox(height: 24),
          
          // Pertemuan selector
          if (_pertemuanList.isNotEmpty) ...[
            _buildPertemuanSelector(),
            const SizedBox(height: 24),
          ],
          
          // Menu Actions
          _buildMenuActions(),
        ],
      ),
    );
  }

  Widget _buildStatisticsGrid() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Statistik Kelas',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: Colors.grey[800],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _buildModernStatCard(
                  'Mahasiswa',
                  _stats['mahasiswa'] ?? 0,
                  Icons.people_outline,
                  Colors.blue,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildModernStatCard(
                  'Pertemuan',
                  _stats['pertemuan'] ?? 0,
                  Icons.calendar_today_outlined,
                  Colors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildModernStatCard(
                  'Tugas',
                  _stats['tugas'] ?? 0,
                  Icons.assignment_outlined,
                  Colors.orange,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildModernStatCard(
                  'Kehadiran',
                  _stats['kehadiran'] ?? 0,
                  Icons.check_circle_outline,
                  Colors.purple,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildModernStatCard(String title, int count, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 12),
          Text(
            count.toString(),
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAttendanceCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.indigo.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.analytics_outlined, color: Colors.indigo),
              ),
              const SizedBox(width: 12),
              Text(
                'Statistik Presensi',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          
          // Attendance stats row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildModernPresensiStat('Hadir', _stats['hadir'] ?? 0, Colors.green),
              _buildModernPresensiStat('Izin', _stats['izin'] ?? 0, Colors.blue),
              _buildModernPresensiStat('Sakit', _stats['sakit'] ?? 0, Colors.orange),
              _buildModernPresensiStat('Alpha', _stats['alpha'] ?? 0, Colors.red),
            ],
          ),
          
          const SizedBox(height: 24),
          
          // Progress bar kehadiran
          // if (_stats['pertemuan'] != null && _stats['pertemuan']! > 0 && _stats['mahasiswa'] != null && _stats['mahasiswa']! > 0)
          //   Column(
          //     crossAxisAlignment: CrossAxisAlignment.start,
          //     children: [
          //       Row(
          //         mainAxisAlignment: MainAxisAlignment.spaceBetween,
          //         children: [
          //           Text(
          //             'Tingkat Kehadiran',
          //             style: TextStyle(
          //               fontSize: 14,
          //               fontWeight: FontWeight.w600,
          //               color: Colors.grey[700],
          //             ),
          //           ),
          //           Text(
          //             '${_calculateKehadiranPercentage().toStringAsFixed(1)}%',
          //             style: TextStyle(
          //               fontSize: 14,
          //               fontWeight: FontWeight.bold,
          //               color: _getKehadiranColor(),
          //             ),
          //           ),
          //         ],
          //       ),
          //       const SizedBox(height: 8),
          //       ClipRRect(
          //         borderRadius: BorderRadius.circular(8),
          //         child: LinearProgressIndicator(
          //           value: _calculateKehadiranPercentage() / 100,
          //           minHeight: 8,
          //           backgroundColor: Colors.grey.shade200,
          //           valueColor: AlwaysStoppedAnimation<Color>(_getKehadiranColor()),
          //         ),
          //       ),
          //       const SizedBox(height: 8),
          //       Text(
          //         '${_stats['kehadiran'] ?? 0} dari ${_stats['pertemuan']! * _stats['mahasiswa']!} total kehadiran',
          //         style: TextStyle(
          //           fontSize: 12,
          //           color: Colors.grey[600],
          //         ),
          //       ),
          //     ],
          //   ),
     
        ],
      ),
    );
  }

  Widget _buildModernPresensiStat(String title, int count, Color color) {
    return Column(
      children: [
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(
              count.toString(),
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          title,
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildPertemuanSelector() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pilih Pertemuan',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: Colors.grey[800],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  value: _selectedPertemuanId,
                  decoration: InputDecoration(
                    labelText: 'Pilih Pertemuan',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.blue, width: 2),
                    ),
                    prefixIcon: Icon(Icons.calendar_today_outlined, color: Colors.grey[600]),
                    filled: true,
                    fillColor: Colors.grey[50],
                  ),
                  items: [
                    const DropdownMenuItem<int>(
                      value: null,
                      child: Text('Semua Pertemuan'),
                    ),
                    ..._pertemuanList.map((pertemuan) {
                      return DropdownMenuItem<int>(
                        value: pertemuan['id'] as int,
                        child: Text(
                          'Pertemuan ${pertemuan['pertemuan_ke']} - ${DateFormat('dd/MM/yyyy').format(DateTime.parse(pertemuan['tanggal']))}',
                        ),
                      );
                    }),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _selectedPertemuanId = value;
                    });
                  },
                ),
              ),
              const SizedBox(width: 12),
              Container(
                height: 56,
                width: 56,
                decoration: BoxDecoration(
                  color: Colors.blue,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: IconButton(
                  onPressed: _showAddPertemuanDialog,
                  icon: const Icon(
                    Icons.add,
                    color: Colors.white,
                    size: 24,
                  ),
                  tooltip: 'Tambah Pertemuan',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMenuActions() {
    final menuItems = [
      {
        'icon': Icons.people_outline,
        'title': 'Daftar Mahasiswa',
        'subtitle': '${_stats['mahasiswa']} mahasiswa terdaftar',
        'color': Colors.blue,
        'onTap': _navigateToMahasiswaScreen,
      },
      {
        'icon': Icons.how_to_reg_outlined,
        'title': 'Presensi',
        'subtitle': 'Input dan lihat presensi per pertemuan',
        'color': Colors.green,
        'onTap': _navigateToPresensiScreen,
      },
      {
        'icon': Icons.assignment_outlined,
        'title': 'Tugas',
        'subtitle': 'Input dan lihat tugas kelas',
        'color': Colors.orange,
        'onTap': _navigateToTugasScreen,
      },
      {
        'icon': Icons.school_outlined,
        'title': 'UTS',
        'subtitle': 'Input dan lihat nilai UTS',
        'color': Colors.purple,
        'onTap': _navigateToUTSScreen,
      },
      {
        'icon': Icons.grade_outlined,
        'title': 'UAS',
        'subtitle': 'Input dan lihat nilai UAS',
        'color': Colors.indigo,
        'onTap': _navigateToUASScreen,
      },
      {
        'icon': Icons.work_outline,
        'title': 'Proses Kerja',
        'subtitle': 'Input dan lihat nilai proses kerja',
        'color': Colors.cyan,
        'onTap': _navigateToProsesKerjaScreen,
      },
      {
        'icon': Icons.assignment_turned_in_outlined,
        'title': 'Hasil Kerja',
        'subtitle': 'Input dan lihat nilai hasil kerja',
        'color': Colors.pink,
        'onTap': _navigateToHasilKerjaScreen,
      },
      {
        'icon': Icons.settings_outlined,
        'title': 'Bobot Penilaian',
        'subtitle': 'Konfigurasi rasio penilaian',
        'color': Colors.teal,
        'onTap': _navigateToBobotPenilaianScreen,
      },
      {
        'icon': Icons.picture_as_pdf_outlined,
        'title': 'Laporan Nilai',
        'subtitle': 'Lihat dan bagikan PDF nilai',
        'color': Colors.red,
        'onTap': _navigateToLaporanNilaiScreen,
      },
      {
        'icon': Icons.photo_library_outlined,
        'title': 'Dokumentasi',
        'subtitle': 'Dokumentasi kelas per pertemuan',
        'color': Colors.brown,
        'onTap': _navigateToDokumentasiScreen,
      },
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: menuItems.map((item) {
          final isLast = menuItems.indexOf(item) == menuItems.length - 1;
          return Column(
            children: [
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: (item['color'] as Color).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    item['icon'] as IconData,
                    color: item['color'] as Color,
                    size: 24,
                  ),
                ),
                title: Text(
                  item['title'] as String,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
                subtitle: Text(
                  item['subtitle'] as String,
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 14,
                  ),
                ),
                trailing: Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: Colors.grey[400],
                ),
                onTap: item['onTap'] as VoidCallback,
              ),
              if (!isLast) 
                Divider(
                  height: 1,
                  indent: 72,
                  color: Colors.grey[200],
                ),
            ],
          );
        }).toList(),
      ),
    );
  }

  void _showAddPertemuanDialog() {
    final _formKey = GlobalKey<FormState>();
    final _pertemuanKeController = TextEditingController();
    final _topikController = TextEditingController();
    DateTime? selectedDate;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Tambah Pertemuan'),
          content: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _pertemuanKeController,
                  decoration: const InputDecoration(
                    labelText: 'Pertemuan Ke',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Pertemuan ke harus diisi';
                    }
                    if (int.tryParse(value) == null) {
                      return 'Masukkan angka yang valid';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _topikController,
                  decoration: const InputDecoration(
                    labelText: 'Topik Pertemuan',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Topik pertemuan harus diisi';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (date != null) {
                      setState(() {
                        selectedDate = date;
                      });
                    }
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Tanggal Pertemuan',
                      border: OutlineInputBorder(),
                      suffixIcon: Icon(Icons.calendar_today),
                    ),
                    child: Text(
                      selectedDate != null
                          ? DateFormat('dd/MM/yyyy').format(selectedDate!)
                          : 'Pilih tanggal pertemuan',
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('BATAL'),
            ),
            TextButton(
              onPressed: () async {
                if (_formKey.currentState!.validate() && selectedDate != null) {
                  await _savePertemuan(
                    int.parse(_pertemuanKeController.text),
                    _topikController.text,
                    selectedDate!,
                  );
                  if (mounted) Navigator.pop(context);
                } else if (selectedDate == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Pilih tanggal pertemuan')),
                  );
                }
              },
              child: const Text('SIMPAN'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _savePertemuan(int pertemuanKe, String topik, DateTime tanggal) async {
    try {
      final pertemuanData = {
        'mata_kuliah_id': widget.mataKuliahId,
        'pertemuan_ke': pertemuanKe,
        'materi': topik,
        'tanggal': tanggal.toIso8601String().split('T')[0],
        'created_at': DateTime.now().toIso8601String(),
      };

      await DatabaseHelper.instance.insertPertemuan(pertemuanData);
      await _loadStats(); // Reload data

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pertemuan berhasil ditambahkan'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Navigation methods (unchanged)
  void _navigateToMahasiswaScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => KelasMahasiswaScreen(
          kelasId: widget.kelasId,
          namaKelas: widget.namaKelas,
          mataKuliahId: widget.mataKuliahId,
        ),
      ),
    ).then((result) {
      if (result == true) {
        _loadStats();
      }
    });
  }
  
  void _navigateToPresensiScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => KelasPresensiScreen(
          kelasId: widget.kelasId,
          namaKelas: widget.namaKelas,
          mataKuliahId: widget.mataKuliahId,
          selectedPertemuanId: _selectedPertemuanId,
        ),
      ),
    ).then((result) {
      if (result == true) {
        _loadStats();
      }
    });
  }
  
  void _navigateToTugasScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => KelasTugasScreen(
          kelasId: widget.kelasId,
          namaKelas: widget.namaKelas,
          mataKuliahId: widget.mataKuliahId,
          selectedPertemuanId: _selectedPertemuanId,
        ),
      ),
    ).then((result) {
      if (result == true) {
        _loadStats();
      }
    });
  }
  
  void _navigateToUTSScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => KelasNilaiUjianScreen(
          kelasId: widget.kelasId,
          namaKelas: widget.namaKelas,
          jenisUjian: JenisUjian.uts,
        ),
      ),
    ).then((result) {
      if (result == true) {
        _loadStats();
      }
    });
  }
  
  void _navigateToUASScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => KelasNilaiUjianScreen(
          kelasId: widget.kelasId,
          namaKelas: widget.namaKelas,
          jenisUjian: JenisUjian.uas,
        ),
      ),
    ).then((result) {
      if (result == true) {
        _loadStats();
      }
    });
  }
  
  void _navigateToBobotPenilaianScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => KelasBobotPenilaianScreen(
          kelasId: widget.kelasId,
          namaKelas: widget.namaKelas,
        ),
      ),
    ).then((result) {
      if (result == true) {
        _loadStats();
      }
    });
  }
  
  void _navigateToLaporanNilaiScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => KelasLaporanNilaiScreen(
          kelasId: widget.kelasId,
          namaKelas: widget.namaKelas,
          mataKuliahId: widget.mataKuliahId,
        ),
      ),
    );
  }
  
  void _navigateToDokumentasiScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => KelasDokumentasiScreen(
          kelasId: widget.kelasId,
          namaKelas: widget.namaKelas,
          mataKuliahId: widget.mataKuliahId,
        ),
      ),
    ).then((result) {
      if (result == true) {
        _loadStats();
      }
    });
  }
  
  void _navigateToProsesKerjaScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => KelasNilaiProsesHasilScreen(
          kelasId: widget.kelasId,
          namaKelas: widget.namaKelas,
          jenisNilai: JenisNilaiKerja.prosesKerja,
        ),
      ),
    ).then((result) {
      if (result == true) {
        _loadStats();
      }
    });
  }
  
  void _navigateToHasilKerjaScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => KelasNilaiProsesHasilScreen(
          kelasId: widget.kelasId,
          namaKelas: widget.namaKelas,
          jenisNilai: JenisNilaiKerja.hasilKerja,
        ),
      ),
    ).then((result) {
      if (result == true) {
        _loadStats();
      }
    });
  }

  // Helper methods (unchanged)
  double _calculateKehadiranPercentage() {
    final totalMahasiswa = _stats['mahasiswa'] ?? 0;
    final totalPertemuan = _stats['pertemuan'] ?? 0;
    final hadir = _stats['hadir'] ?? 0;
    final izin = _stats['izin'] ?? 0;
    final sakit = _stats['sakit'] ?? 0;
    final alpha = _stats['alpha'] ?? 0;
    
    // Jika tidak ada mahasiswa atau pertemuan, return 0
    if (totalMahasiswa <= 0 || totalPertemuan <= 0) return 0;
    
    // Total kehadiran aktual (hadir + izin + sakit + alpha)
    final totalKehadiranAktual = hadir + izin + sakit + alpha;
    
    // Maksimal kehadiran yang mungkin (mahasiswa × pertemuan)
    final maxKehadiran = totalMahasiswa * totalPertemuan;
    
    // Jika tidak ada data kehadiran sama sekali, return 0
    if (maxKehadiran <= 0 || totalKehadiranAktual <= 0) return 0;
    
    // Hitung persentase berdasarkan yang benar-benar hadir (tidak termasuk alpha)
    // Hadir + Izin + Sakit dianggap sebagai kehadiran yang sah
    final kehadiranSah = hadir + izin + sakit;
    
    // Persentase kehadiran = (kehadiran sah / total kehadiran aktual) × 100
    return (kehadiranSah / totalKehadiranAktual * 100).clamp(0, 100);
  }
  
  Color _getKehadiranColor() {
    final percentage = _calculateKehadiranPercentage();
    
    if (percentage >= 80) return Colors.green;
    if (percentage >= 60) return Colors.lightGreen;
    if (percentage >= 40) return Colors.amber;
    if (percentage >= 20) return Colors.orange;
    return Colors.red;
  }
}