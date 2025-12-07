import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../helpers/database_helper.dart';

class JadwalHariIniScreen extends StatefulWidget {
  const JadwalHariIniScreen({super.key});

  @override
  State<JadwalHariIniScreen> createState() => _JadwalHariIniScreenState();
}

class _JadwalHariIniScreenState extends State<JadwalHariIniScreen> {
  List<Map<String, dynamic>> _todaySchedule = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTodaySchedule();
  }

  Future<void> _loadTodaySchedule() async {
    setState(() => _isLoading = true);
    
    try {
      final db = await DatabaseHelper.instance.database;
      final now = DateTime.now();
      final today = DateFormat('EEEE', 'id_ID').format(now).toLowerCase();
      
      // Map English day names to Indonesian
      final dayMap = {
        'monday': 'senin',
        'tuesday': 'selasa', 
        'wednesday': 'rabu',
        'thursday': 'kamis',
        'friday': 'jumat',
        'saturday': 'sabtu',
        'sunday': 'minggu'
      };
      
      final todayIndo = dayMap[today] ?? today;
      
      // Get today's schedule from jadwal_kelas table
      final results = await db.rawQuery('''
        SELECT k.nama as nama_kelas, jk.jam_mulai, jk.jam_selesai, jk.ruang, 
               mk.nama as mata_kuliah, mk.kode as kode_mata_kuliah,
               COUNT(mkm.mahasiswa_id) as jumlah_mahasiswa
        FROM jadwal_kelas jk
        JOIN kelas k ON jk.kelas_id = k.id
        JOIN mata_kuliah mk ON k.mata_kuliah_id = mk.id
        JOIN semester s ON mk.semester_id = s.id
        LEFT JOIN mata_kuliah_mahasiswa mkm ON mk.id = mkm.mata_kuliah_id
        WHERE LOWER(jk.hari) = ? AND s.is_active = 1
        GROUP BY k.id, jk.id
        ORDER BY jk.jam_mulai
      ''', [todayIndo]);
      
      setState(() {
        _todaySchedule = results;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading today schedule: $e');
      setState(() {
        _todaySchedule = [];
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
          'Jadwal Hari Ini',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.green[600],
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : RefreshIndicator(
              onRefresh: _loadTodaySchedule,
              child: _todaySchedule.isEmpty
                  ? _buildEmptyState()
                  : _buildScheduleList(),
            ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.event_busy_rounded,
            size: 80,
            color: Colors.grey[300],
          ),
          const SizedBox(height: 16),
          Text(
            'Tidak ada jadwal hari ini',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Nikmati hari libur Anda!',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _todaySchedule.length,
      itemBuilder: (context, index) {
        final schedule = _todaySchedule[index];
        return _buildScheduleCard(schedule, index);
      },
    );
  }

  Widget _buildScheduleCard(Map<String, dynamic> schedule, int index) {
    final now = DateTime.now();
    final jamMulai = schedule['jam_mulai'] as String;
    final jamSelesai = schedule['jam_selesai'] as String;
    
    // Parse jam untuk menentukan status
    final mulaiTime = _parseTime(jamMulai);
    final selesaiTime = _parseTime(jamSelesai);
    final currentTime = TimeOfDay.now();
    
    bool isOngoing = _isTimeInRange(currentTime, mulaiTime, selesaiTime);
    bool isUpcoming = _isTimeBefore(currentTime, mulaiTime);
    bool isFinished = _isTimeAfter(currentTime, selesaiTime);
    
    Color statusColor;
    String statusText;
    IconData statusIcon;
    
    if (isOngoing) {
      statusColor = Colors.green;
      statusText = 'Sedang Berlangsung';
      statusIcon = Icons.play_circle_filled;
    } else if (isUpcoming) {
      statusColor = Colors.blue;
      statusText = 'Akan Datang';
      statusIcon = Icons.schedule;
    } else {
      statusColor = Colors.grey;
      statusText = 'Selesai';
      statusIcon = Icons.check_circle;
    }
    
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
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
          // Header dengan status
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.1),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  statusIcon,
                  color: statusColor,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  statusText,
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.green[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${schedule['jumlah_mahasiswa']} mahasiswa',
                    style: TextStyle(
                      color: Colors.green[700],
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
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
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            schedule['nama_kelas'] ?? 'Kelas',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${schedule['kode_mata_kuliah']} - ${schedule['mata_kuliah']}',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                
                // Info waktu dan ruang
                Row(
                  children: [
                    Expanded(
                      child: _buildInfoItem(
                        Icons.access_time,
                        'Waktu',
                        '$jamMulai - $jamSelesai',
                        Colors.blue,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildInfoItem(
                        Icons.location_on,
                        'Ruang',
                        schedule['ruang'] ?? 'Tidak ada',
                        Colors.orange,
                      ),
                    ),
                  ],
                ),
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

  TimeOfDay _parseTime(String timeString) {
    final parts = timeString.split(':');
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }

  bool _isTimeInRange(TimeOfDay current, TimeOfDay start, TimeOfDay end) {
    final currentMinutes = current.hour * 60 + current.minute;
    final startMinutes = start.hour * 60 + start.minute;
    final endMinutes = end.hour * 60 + end.minute;
    
    return currentMinutes >= startMinutes && currentMinutes <= endMinutes;
  }

  bool _isTimeBefore(TimeOfDay current, TimeOfDay target) {
    final currentMinutes = current.hour * 60 + current.minute;
    final targetMinutes = target.hour * 60 + target.minute;
    
    return currentMinutes < targetMinutes;
  }

  bool _isTimeAfter(TimeOfDay current, TimeOfDay target) {
    final currentMinutes = current.hour * 60 + current.minute;
    final targetMinutes = target.hour * 60 + target.minute;
    
    return currentMinutes > targetMinutes;
  }
}