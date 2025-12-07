import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../helpers/database_helper.dart';

class DeadlineTerdekatScreen extends StatefulWidget {
  const DeadlineTerdekatScreen({super.key});

  @override
  State<DeadlineTerdekatScreen> createState() => _DeadlineTerdekatScreenState();
}

class _DeadlineTerdekatScreenState extends State<DeadlineTerdekatScreen> {
  List<Map<String, dynamic>> _upcomingDeadlines = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUpcomingDeadlines();
  }

  Future<void> _loadUpcomingDeadlines() async {
    setState(() => _isLoading = true);
    
    try {
      final db = await DatabaseHelper.instance.database;
      
      // Load upcoming deadlines from tugas_kelas and catatan
      final results = await db.rawQuery('''
        SELECT 
          'tugas' as type, 
          tk.id,
          tk.judul as title, 
          tk.deskripsi,
          tk.deadline, 
          mk.nama as context,
          mk.kode as kode_mata_kuliah,
          k.nama as nama_kelas,
          COUNT(nk.id) as jumlah_nilai
        FROM tugas_kelas tk
        JOIN kelas k ON tk.kelas_id = k.id
        JOIN mata_kuliah mk ON k.mata_kuliah_id = mk.id
        LEFT JOIN nilai_kelas nk ON tk.id = nk.tugas_kelas_id
        WHERE tk.deadline IS NOT NULL AND datetime(tk.deadline) > datetime('now')
        GROUP BY tk.id
        
        UNION ALL
        
        SELECT 
          'catatan' as type,
          cp.id,
          cp.judul as title,
          cp.deskripsi,
          cp.deadline,
          'Catatan Pribadi' as context,
          '' as kode_mata_kuliah,
          '' as nama_kelas,
          0 as jumlah_nilai
        FROM catatan_pribadi cp
        WHERE cp.deadline IS NOT NULL AND datetime(cp.deadline) > datetime('now') AND cp.selesai = 0
        
        ORDER BY deadline ASC
        LIMIT 100
      ''');
      
      setState(() {
        _upcomingDeadlines = results;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading upcoming deadlines: $e');
      setState(() {
        _upcomingDeadlines = [];
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          'Deadline Terdekat',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.orange[600],
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          // Header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.orange[600]!,
                  Colors.orange[400]!,
                ],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.schedule_rounded,
                      color: Colors.white.withOpacity(0.9),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Deadline yang akan datang',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${_upcomingDeadlines.length} deadline aktif',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          
          // Content
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(),
                  )
                : RefreshIndicator(
                    onRefresh: _loadUpcomingDeadlines,
                    child: _upcomingDeadlines.isEmpty
                        ? _buildEmptyState()
                        : _buildDeadlinesList(),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.event_available_rounded,
            size: 80,
            color: Colors.grey[300],
          ),
          const SizedBox(height: 16),
          Text(
            'Tidak ada deadline',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Semua tugas sudah selesai!',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeadlinesList() {
    // Group deadlines by urgency
    final urgentDeadlines = <Map<String, dynamic>>[];
    final soonDeadlines = <Map<String, dynamic>>[];
    final laterDeadlines = <Map<String, dynamic>>[];
    
    final now = DateTime.now();
    
    for (final deadline in _upcomingDeadlines) {
      final deadlineDate = DateTime.parse(deadline['deadline']);
      final daysLeft = deadlineDate.difference(now).inDays;
      
      if (daysLeft <= 1) {
        urgentDeadlines.add(deadline);
      } else if (daysLeft <= 7) {
        soonDeadlines.add(deadline);
      } else {
        laterDeadlines.add(deadline);
      }
    }
    
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (urgentDeadlines.isNotEmpty) ...[
          _buildSectionHeader('Sangat Mendesak', urgentDeadlines.length, Colors.red),
          ...urgentDeadlines.map((deadline) => _buildDeadlineCard(deadline)).toList(),
          const SizedBox(height: 24),
        ],
        
        if (soonDeadlines.isNotEmpty) ...[
          _buildSectionHeader('Minggu Ini', soonDeadlines.length, Colors.orange),
          ...soonDeadlines.map((deadline) => _buildDeadlineCard(deadline)).toList(),
          const SizedBox(height: 24),
        ],
        
        if (laterDeadlines.isNotEmpty) ...[
          _buildSectionHeader('Nanti', laterDeadlines.length, Colors.blue),
          ...laterDeadlines.map((deadline) => _buildDeadlineCard(deadline)).toList(),
        ],
      ],
    );
  }

  Widget _buildSectionHeader(String title, int count, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '$count item',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeadlineCard(Map<String, dynamic> deadline) {
    final deadlineDate = DateTime.parse(deadline['deadline']);
    final now = DateTime.now();
    final daysLeft = deadlineDate.difference(now).inDays;
    final hoursLeft = deadlineDate.difference(now).inHours;
    
    Color urgencyColor;
    String timeLeftText;
    IconData urgencyIcon;
    
    if (daysLeft < 0) {
      urgencyColor = Colors.red[700]!;
      timeLeftText = 'Terlambat';
      urgencyIcon = Icons.warning;
    } else if (daysLeft == 0) {
      if (hoursLeft <= 2) {
        urgencyColor = Colors.red[600]!;
        timeLeftText = 'Sangat Mendesak';
        urgencyIcon = Icons.priority_high;
      } else {
        urgencyColor = Colors.red[500]!;
        timeLeftText = 'Hari ini';
        urgencyIcon = Icons.today;
      }
    } else if (daysLeft == 1) {
      urgencyColor = Colors.orange[600]!;
      timeLeftText = 'Besok';
      urgencyIcon = Icons.schedule;
    } else if (daysLeft <= 7) {
      urgencyColor = Colors.orange[500]!;
      timeLeftText = '$daysLeft hari lagi';
      urgencyIcon = Icons.event;
    } else {
      urgencyColor = Colors.blue[600]!;
      timeLeftText = '$daysLeft hari lagi';
      urgencyIcon = Icons.event_available;
    }
    
    final isTask = deadline['type'] == 'tugas';
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: urgencyColor.withOpacity(0.3),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header dengan urgency
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: urgencyColor.withOpacity(0.1),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  urgencyIcon,
                  color: urgencyColor,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  timeLeftText,
                  style: TextStyle(
                    color: urgencyColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isTask ? Colors.orange[100] : Colors.purple[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isTask ? Icons.assignment : Icons.note,
                        size: 12,
                        color: isTask ? Colors.orange[700] : Colors.purple[700],
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isTask ? 'Tugas' : 'Catatan',
                        style: TextStyle(
                          color: isTask ? Colors.orange[700] : Colors.purple[700],
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          // Content
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  deadline['title'] ?? 'Tidak ada judul',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  deadline['context'] ?? '',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
                
                if (isTask && deadline['nama_kelas'] != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    deadline['nama_kelas'],
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[500],
                    ),
                  ),
                ],
                
                if (deadline['deskripsi'] != null && deadline['deskripsi'].toString().isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      deadline['deskripsi'],
                      style: const TextStyle(
                        fontSize: 14,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                
                const SizedBox(height: 16),
                
                // Info deadline
                Row(
                  children: [
                    Expanded(
                      child: _buildInfoItem(
                        Icons.access_time,
                        'Waktu',
                        DateFormat('HH:mm').format(deadlineDate),
                        urgencyColor,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildInfoItem(
                        Icons.calendar_today,
                        'Tanggal',
                        DateFormat('dd/MM/yyyy').format(deadlineDate),
                        Colors.blue,
                      ),
                    ),
                  ],
                ),
                
                if (isTask) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            _showDeadlineDetails(deadline);
                          },
                          icon: const Icon(Icons.visibility_outlined, size: 16),
                          label: const Text('Detail'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.blue,
                            side: BorderSide(color: Colors.blue.withOpacity(0.3)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            _showGradingDialog(deadline);
                          },
                          icon: const Icon(Icons.grade, size: 16),
                          label: const Text('Nilai'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: urgencyColor,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: color,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  void _showDeadlineDetails(Map<String, dynamic> deadline) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(deadline['title']),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Mata Kuliah: ${deadline['context']}'),
              if (deadline['nama_kelas'] != null)
                Text('Kelas: ${deadline['nama_kelas']}'),
              Text('Deadline: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.parse(deadline['deadline']))}'),
              if (deadline['deskripsi'] != null && deadline['deskripsi'].toString().isNotEmpty) ...[
                const SizedBox(height: 8),
                const Text('Deskripsi:', style: TextStyle(fontWeight: FontWeight.bold)),
                Text(deadline['deskripsi']),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  void _showGradingDialog(Map<String, dynamic> deadline) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Penilaian: ${deadline['title']}'),
        content: const Text('Fitur penilaian akan segera tersedia.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }
}