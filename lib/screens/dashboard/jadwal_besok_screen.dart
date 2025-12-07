import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../helpers/database_helper.dart';

class JadwalBesokScreen extends StatefulWidget {
  const JadwalBesokScreen({super.key});

  @override
  State<JadwalBesokScreen> createState() => _JadwalBesokScreenState();
}

class _JadwalBesokScreenState extends State<JadwalBesokScreen> {
  List<Map<String, dynamic>> _tomorrowSchedule = [];
  bool _isLoading = true;
  String _tomorrowDate = '';

  @override
  void initState() {
    super.initState();
    _loadTomorrowSchedule();
  }

  Future<void> _loadTomorrowSchedule() async {
    setState(() => _isLoading = true);
    
    try {
      final db = await DatabaseHelper.instance.database;
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      final tomorrowDay = DateFormat('EEEE', 'id_ID').format(tomorrow).toLowerCase();
      
      // Set tanggal besok untuk ditampilkan
      _tomorrowDate = DateFormat('EEEE, dd MMMM yyyy', 'id_ID').format(tomorrow);
      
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
      
      final tomorrowIndo = dayMap[tomorrowDay] ?? tomorrowDay;
      
      // Get tomorrow's schedule from jadwal_kelas table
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
      ''', [tomorrowIndo]);
      
      setState(() {
        _tomorrowSchedule = results;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading tomorrow schedule: $e');
      setState(() {
        _tomorrowSchedule = [];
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
          'Jadwal Besok',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.indigo[600],
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          // Header dengan tanggal
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.indigo[600]!,
                  Colors.indigo[400]!,
                ],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.event_rounded,
                      color: Colors.white.withOpacity(0.9),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Jadwal untuk',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  _tomorrowDate,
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
                    onRefresh: _loadTomorrowSchedule,
                    child: _tomorrowSchedule.isEmpty
                        ? _buildEmptyState()
                        : _buildScheduleList(),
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
            'Tidak ada jadwal besok',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Hari libur untuk besok!',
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
      itemCount: _tomorrowSchedule.length,
      itemBuilder: (context, index) {
        final schedule = _tomorrowSchedule[index];
        return _buildScheduleCard(schedule, index);
      },
    );
  }

  Widget _buildScheduleCard(Map<String, dynamic> schedule, int index) {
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
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.indigo.withOpacity(0.1),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.schedule,
                  color: Colors.indigo,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  'Akan Datang',
                  style: TextStyle(
                    color: Colors.indigo,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.indigo[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${schedule['jumlah_mahasiswa']} mahasiswa',
                    style: TextStyle(
                      color: Colors.indigo[700],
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
                        '${schedule['jam_mulai']} - ${schedule['jam_selesai']}',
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
                
                const SizedBox(height: 12),
                
                // Reminder button
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Reminder untuk ${schedule['nama_kelas']} telah diatur'),
                          backgroundColor: Colors.indigo,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.notifications_outlined, size: 16),
                    label: const Text('Atur Reminder'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.indigo,
                      side: BorderSide(color: Colors.indigo.withOpacity(0.3)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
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
}