import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../helpers/database_helper.dart';

class AktivitasTerbaruScreen extends StatefulWidget {
  const AktivitasTerbaruScreen({super.key});

  @override
  State<AktivitasTerbaruScreen> createState() => _AktivitasTerbaruScreenState();
}

class _AktivitasTerbaruScreenState extends State<AktivitasTerbaruScreen> {
  List<Map<String, dynamic>> _recentActivities = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRecentActivities();
  }

  Future<void> _loadRecentActivities() async {
    setState(() => _isLoading = true);
    
    try {
      final db = await DatabaseHelper.instance.database;
      
      // Load recent activities from multiple sources
      final results = await db.rawQuery('''
        SELECT 
          'bimbingan' as type,
          lb.tanggal,
          lb.catatan as description,
          m.nama as nama_mahasiswa,
          m.nim,
          lb.created_at,
          bs.judul as judul_skripsi
        FROM log_bimbingan lb
        JOIN bimbingan_skripsi bs ON lb.bimbingan_skripsi_id = bs.id
        JOIN mahasiswa m ON bs.mahasiswa_id = m.id
        
        UNION ALL
        
        SELECT 
          'tugas' as type,
          tk.created_at as tanggal,
          'Tugas baru: ' || tk.judul as description,
          '' as nama_mahasiswa,
          '' as nim,
          tk.created_at,
          mk.nama as judul_skripsi
        FROM tugas_kelas tk
        JOIN kelas k ON tk.kelas_id = k.id
        JOIN mata_kuliah mk ON k.mata_kuliah_id = mk.id
        
        UNION ALL
        
        SELECT 
          'catatan' as type,
          cp.created_at as tanggal,
          'Catatan: ' || cp.judul as description,
          '' as nama_mahasiswa,
          '' as nim,
          cp.created_at,
          CASE WHEN cp.selesai = 1 THEN 'Selesai' ELSE 'Belum Selesai' END as judul_skripsi
        FROM catatan_pribadi cp
        
        ORDER BY created_at DESC
        LIMIT 50
      ''');
      
      setState(() {
        _recentActivities = results;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading recent activities: $e');
      setState(() {
        _recentActivities = [];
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
          'Aktivitas Terbaru',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.blue[600],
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
                  Colors.blue[600]!,
                  Colors.blue[400]!,
                ],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.history_rounded,
                      color: Colors.white.withOpacity(0.9),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Riwayat aktivitas akademik',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${_recentActivities.length} aktivitas terbaru',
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
                    onRefresh: _loadRecentActivities,
                    child: _recentActivities.isEmpty
                        ? _buildEmptyState()
                        : _buildActivitiesList(),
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
            Icons.history_toggle_off_rounded,
            size: 80,
            color: Colors.grey[300],
          ),
          const SizedBox(height: 16),
          Text(
            'Belum ada aktivitas',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Aktivitas akan muncul di sini',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivitiesList() {
    // Group activities by date
    final groupedActivities = <String, List<Map<String, dynamic>>>{};
    
    for (final activity in _recentActivities) {
      final date = DateTime.parse(activity['created_at']);
      final dateKey = DateFormat('yyyy-MM-dd').format(date);
      
      if (!groupedActivities.containsKey(dateKey)) {
        groupedActivities[dateKey] = [];
      }
      groupedActivities[dateKey]!.add(activity);
    }
    
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: groupedActivities.length,
      itemBuilder: (context, index) {
        final dateKey = groupedActivities.keys.elementAt(index);
        final activities = groupedActivities[dateKey]!;
        final date = DateTime.parse(dateKey);
        
        return _buildDateGroup(date, activities, index);
      },
    );
  }

  Widget _buildDateGroup(DateTime date, List<Map<String, dynamic>> activities, int index) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final activityDate = DateTime(date.year, date.month, date.day);
    
    String dateLabel;
    if (activityDate == today) {
      dateLabel = 'Hari Ini';
    } else if (activityDate == yesterday) {
      dateLabel = 'Kemarin';
    } else {
      dateLabel = DateFormat('EEEE, dd MMMM yyyy', 'id_ID').format(date);
    }
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Date header
        Container(
          margin:  EdgeInsets.only(bottom: 12, top: index == 0 ? 0 : 24),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.blue[100],
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  dateLabel,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.blue[700],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${activities.length} aktivitas',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
        
        // Activities for this date
        ...activities.map((activity) => _buildActivityCard(activity)).toList(),
      ],
    );
  }

  Widget _buildActivityCard(Map<String, dynamic> activity) {
    final type = activity['type'] as String;
    final createdAt = DateTime.parse(activity['created_at']);
    
    IconData icon;
    Color color;
    String title;
    
    switch (type) {
      case 'bimbingan':
        icon = Icons.people_rounded;
        color = Colors.green;
        title = 'Bimbingan ${activity['nama_mahasiswa']}';
        break;
      case 'tugas':
        icon = Icons.assignment_rounded;
        color = Colors.orange;
        title = 'Tugas Baru';
        break;
      case 'catatan':
        icon = Icons.note_rounded;
        color = Colors.purple;
        title = 'Catatan Pribadi';
        break;
      default:
        icon = Icons.info_rounded;
        color = Colors.grey;
        title = 'Aktivitas';
    }
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Icon
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Icon(
                icon,
                color: color,
                size: 24,
              ),
            ),
            
            const SizedBox(width: 16),
            
            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        DateFormat('HH:mm').format(createdAt),
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 4),
                  
                  Text(
                    activity['description'] ?? '',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  
                  if (type == 'bimbingan' && activity['nim'] != null && activity['nim'].toString().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'NIM: ${activity['nim']}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[500],
                      ),
                    ),
                  ],
                  
                  if (activity['judul_skripsi'] != null && activity['judul_skripsi'].toString().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        activity['judul_skripsi'],
                        style: TextStyle(
                          fontSize: 11,
                          color: color,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}