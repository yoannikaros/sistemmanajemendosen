import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../helpers/database_helper.dart';

class KelasPresensiScreen extends StatefulWidget {
  final int kelasId;
  final String namaKelas;
  final int mataKuliahId;
  final int? selectedPertemuanId;

  const KelasPresensiScreen({
    super.key,
    required this.kelasId,
    required this.namaKelas,
    required this.mataKuliahId,
    this.selectedPertemuanId,
  });

  @override
  State<KelasPresensiScreen> createState() => _KelasPresensiScreenState();
}

class _KelasPresensiScreenState extends State<KelasPresensiScreen> {
  List<Map<String, dynamic>> _pertemuanList = [];
  List<Map<String, dynamic>> _mahasiswaList = [];
  Map<String, dynamic> _stats = {};
  bool _isLoading = true;
  int? _selectedPertemuanId;

  @override
  void initState() {
    super.initState();
    // Initialize with the passed pertemuanId if available
    if (widget.selectedPertemuanId != null) {
      _selectedPertemuanId = widget.selectedPertemuanId;
    }
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    
    try {
      // Load pertemuan list
      final pertemuanData = await DatabaseHelper.instance.getPertemuanByMataKuliah(widget.mataKuliahId);
      
      // Load stats dengan penanganan error
      Map<String, dynamic> statsData;
      try {
        statsData = await DatabaseHelper.instance.getPresensiStatsKelas(widget.kelasId);
      } catch (e) {
        // Jika error, gunakan nilai default
        statsData = {
          'total_pertemuan': 0,
          'total_mahasiswa': 0,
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
          _stats = statsData;
          _isLoading = false;
        });
        
        // If we have a selected pertemuan, load the mahasiswa list for that pertemuan
        if (_selectedPertemuanId != null) {
          _loadMahasiswaForPresensi();
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _pertemuanList = [];
          _stats = {
            'total_pertemuan': 0,
            'total_mahasiswa': 0,
            'total_kehadiran': 0,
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

  Future<void> _loadMahasiswaForPresensi() async {
    if (_selectedPertemuanId == null) return;
    
    try {
      setState(() => _isLoading = true);
      
      final mahasiswaData = await DatabaseHelper.instance.getMahasiswaForPresensiKelas(
        widget.kelasId,
        _selectedPertemuanId!,
      );
      
      // Create a deep copy of the data to avoid read-only issues
      final mutableData = mahasiswaData.map((item) {
        final data = Map<String, dynamic>.from(item);
        
        // Pastikan status selalu ada dan valid
        if (!data.containsKey('status') || data['status'] == null) {
          // Jika tidak ada status, gunakan nilai hadir untuk menentukan status
          data['status'] = (data['hadir'] == 1) ? 'hadir' : 'alpha';
        }
        
        return data;
      }).toList();
      
      if (mounted) {
        setState(() {
          _mahasiswaList = mutableData;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _mahasiswaList = [];
          _isLoading = false;
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat data mahasiswa: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Presensi - ${widget.namaKelas}'),
        elevation: 0,
        actions: [
          if (_selectedPertemuanId != null)
            IconButton(
              icon: const Icon(Icons.save),
              tooltip: 'Simpan semua presensi',
              onPressed: _saveAllPresensi,
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh data',
            onPressed: _loadData,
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
      child: Padding(
        padding: const EdgeInsets.only(bottom: 80),
        child: Column(
          children: [
        // Stats card
        Container(
          margin: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.blue.shade700, Colors.blue.shade500],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.blue.withOpacity(0.3),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.insert_chart, color: Colors.white),
                    SizedBox(width: 8),
                    Text(
                      'Statistik Presensi',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const Divider(color: Colors.white30),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStatItem('Pertemuan', _stats['total_pertemuan']?.toString() ?? '0'),
                    _buildStatItem('Mahasiswa', _stats['total_mahasiswa']?.toString() ?? '0'),
                    _buildStatItem('Total Hadir', _stats['total_kehadiran']?.toString() ?? '0'),
                  ],
                ),
                const SizedBox(height: 12),
                // Statistik detail presensi
                if (_stats['hadir'] != null || _stats['izin'] != null || 
                    _stats['sakit'] != null || _stats['alpha'] != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildDetailStat('Hadir', _stats['hadir'] ?? 0, Colors.green),
                        _buildDetailStat('Izin', _stats['izin'] ?? 0, Colors.amber),
                        _buildDetailStat('Sakit', _stats['sakit'] ?? 0, Colors.orange),
                        _buildDetailStat('Alpha', _stats['alpha'] ?? 0, Colors.red),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        
        // Pertemuan selector - only show if no pertemuan was pre-selected
        if (widget.selectedPertemuanId == null)
          Card(
            margin: const EdgeInsets.all(16),
            elevation: 3,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.calendar_today, color: Colors.blue),
                      const SizedBox(width: 8),
                      Text(
                        'Pilih Pertemuan',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<int>(
                    decoration: InputDecoration(
                      labelText: 'Pertemuan',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      filled: true,
                      fillColor: Colors.grey.shade50,
                      prefixIcon: const Icon(Icons.event_note),
                    ),
                    value: _selectedPertemuanId,
                    items: _pertemuanList.map((pertemuan) {
                      return DropdownMenuItem<int>(
                        value: pertemuan['id'] as int,
                        child: Text(_getPertemuanInfo(pertemuan['id'] as int)),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedPertemuanId = value;
                      });
                      _loadMahasiswaForPresensi();
                    },
                  ),
                ],
              ),
            ),
          ),
        // Display selected pertemuan info when pre-selected
        if (widget.selectedPertemuanId != null && _selectedPertemuanId != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              'Pertemuan: ${_getPertemuanInfo(_selectedPertemuanId!)}',
              style: Theme.of(context).textTheme.titleMedium!.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.blue.shade800,
              ),
            ),
          ),  
        
        const SizedBox(height: 16),
        
        // Mahasiswa list for presensi
        _selectedPertemuanId == null
            ? _buildSelectPertemuanPrompt()
            : _mahasiswaList.isEmpty
                ? const SizedBox(
                    height: 200,
                    child: Center(child: CircularProgressIndicator()),
                  )
                : _buildMahasiswaList(),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  // Widget untuk menampilkan statistik detail presensi
  Widget _buildDetailStat(String label, int count, Color color) {
    return Column(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.3),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Center(
            child: Text(
              count.toString(),
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildSelectPertemuanPrompt() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.how_to_reg_outlined,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'Pilih pertemuan untuk input presensi',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMahasiswaList() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: _mahasiswaList.asMap().entries.map((entry) {
          final index = entry.key;
        final mahasiswa = _mahasiswaList[index];
        final status = mahasiswa['status'] as String? ?? 'alpha';
        
        Color statusColor;
        IconData statusIcon;
        
        switch (status) {
          case 'hadir':
            statusColor = Colors.green;
            statusIcon = Icons.check_circle;
            break;
          case 'izin':
            statusColor = Colors.amber;
            statusIcon = Icons.event_busy;
            break;
          case 'sakit':
            statusColor = Colors.orange;
            statusIcon = Icons.healing;
            break;
          case 'alpha':
          default:
            statusColor = Colors.red;
            statusIcon = Icons.cancel;
            break;
        }
        
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: CircleAvatar(
              backgroundColor: statusColor.withOpacity(0.2),
              child: Icon(
                statusIcon,
                color: statusColor,
              ),
            ),
            title: Text(
              mahasiswa['nama'],
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('NIM: ${mahasiswa['nim']}'),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: statusColor.withOpacity(0.3)),
                  ),
                  child: Text(
                    status.toUpperCase(),
                    style: TextStyle(
                      fontSize: 10,
                      color: statusColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            trailing: PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              onSelected: (String value) async {
                // Simpan status lama untuk rollback jika gagal
                final oldStatus = mahasiswa['status'] as String? ?? 'alpha';
                
                // Update local state immediately for UI feedback
                setState(() {
                  _mahasiswaList[index]['status'] = value;
                  // Update nilai hadir juga berdasarkan status
                  _mahasiswaList[index]['hadir'] = (value == 'hadir') ? 1 : 0;
                });
                
                // Auto-save the change
                try {
                  await DatabaseHelper.instance.updatePresensiStatusKelas(
                    widget.kelasId,
                    _selectedPertemuanId!,
                    mahasiswa['id'] as int,
                    value,
                  );
                  
                  // Show subtle indicator of success
                  if (mounted) {
                    // Gunakan ScaffoldMessenger dengan cara yang lebih aman
                    ScaffoldMessenger.of(context).hideCurrentSnackBar();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Status ${value.toUpperCase()}: ${mahasiswa['nama']}'),
                        duration: const Duration(seconds: 1),
                        behavior: SnackBarBehavior.floating,
                        // Gunakan margin saja tanpa width
                        margin: const EdgeInsets.symmetric(horizontal: 50, vertical: 8),
                      ),
                    );
                  }
                } catch (e) {
                  // Revert state if save failed
                  setState(() {
                    _mahasiswaList[index]['status'] = oldStatus;
                    _mahasiswaList[index]['hadir'] = (oldStatus == 'hadir') ? 1 : 0;
                  });
                  
                  if (mounted) {
                    // Gunakan ScaffoldMessenger dengan cara yang lebih aman
                    ScaffoldMessenger.of(context).hideCurrentSnackBar();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Gagal menyimpan: $e')),
                    );
                  }
                }
              },
              itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                const PopupMenuItem<String>(
                  value: 'hadir',
                  child: Row(
                    children: [
                      Icon(Icons.check_circle, color: Colors.green),
                      SizedBox(width: 8),
                      Text('Hadir'),
                    ],
                  ),
                ),
                const PopupMenuItem<String>(
                  value: 'izin',
                  child: Row(
                    children: [
                      Icon(Icons.event_busy, color: Colors.amber),
                      SizedBox(width: 8),
                      Text('Izin'),
                    ],
                  ),
                ),
                const PopupMenuItem<String>(
                  value: 'sakit',
                  child: Row(
                    children: [
                      Icon(Icons.healing, color: Colors.orange),
                      SizedBox(width: 8),
                      Text('Sakit'),
                    ],
                  ),
                ),
                const PopupMenuItem<String>(
                  value: 'alpha',
                  child: Row(
                    children: [
                      Icon(Icons.cancel, color: Colors.red),
                      SizedBox(width: 8),
                      Text('Alpha'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
        }).toList(),
      ),
    );
  }

  Future<void> _saveAllPresensi() async {
    if (_selectedPertemuanId == null) return;
    
    // Tampilkan indikator loading
    if (mounted) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Menyimpan presensi...')),
      );
    }
    
    int successCount = 0;
    int errorCount = 0;
    
    try {
      for (final mahasiswa in _mahasiswaList) {
        try {
          // Pastikan status selalu valid
          final status = mahasiswa['status'] as String? ?? 'alpha';
          
          // Gunakan updatePresensiStatusKelas untuk menyimpan status yang lebih spesifik
          await DatabaseHelper.instance.updatePresensiStatusKelas(
            widget.kelasId,
            _selectedPertemuanId!,
            mahasiswa['id'] as int,
            status,
          );
          
          successCount++;
        } catch (individualError) {
          print('Error menyimpan presensi untuk mahasiswa ${mahasiswa['nama']}: $individualError');
          errorCount++;
        }
      }
      
      // Reload stats
      final statsData = await DatabaseHelper.instance.getPresensiStatsKelas(widget.kelasId);
      setState(() {
        _stats = statsData;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(
            errorCount > 0 
              ? 'Berhasil menyimpan $successCount presensi, gagal menyimpan $errorCount presensi'
              : 'Semua presensi berhasil disimpan'
          )),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }
  
  // Helper to format date
  String _formatDate(String dateStr) {
    final date = DateTime.parse(dateStr);
    return DateFormat('dd/MM/yyyy').format(date);
  }
  
  // Get formatted pertemuan info
  String _getPertemuanInfo(int pertemuanId) {
    final pertemuan = _pertemuanList.firstWhere(
      (p) => p['id'] == pertemuanId, 
      orElse: () => {'pertemuan_ke': '?', 'tanggal': DateTime.now().toString()}
    );
    return 'Pertemuan ${pertemuan['pertemuan_ke']} - ${_formatDate(pertemuan['tanggal'])}';
  }
}
