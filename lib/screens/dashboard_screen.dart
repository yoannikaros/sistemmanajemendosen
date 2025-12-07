import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../screens/penelitian/penelitian_list_screen.dart';
import '../helpers/database_helper.dart';
import 'admin/admin_screen.dart';
import 'catatan/catatan_terjadwal_screen.dart';
import 'dashboard/jadwal_hari_ini_screen.dart';
import 'dashboard/jadwal_besok_screen.dart';
import 'dashboard/tugas_hari_ini_screen.dart';
import 'dashboard/aktivitas_terbaru_screen.dart';
import 'dashboard/deadline_terdekat_screen.dart';
import 'mata_kuliah/mata_kuliah_list_screen.dart';
import 'bimbingan/bimbingan_list_screen.dart';
import 'catatan/catatan_list_screen.dart';
import 'admin/mahasiswa/mahasiswa_list_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with TickerProviderStateMixin {
  int _selectedIndex = 0;
  Map<String, dynamic> _dashboardData = {};
  List<Map<String, dynamic>> _recentActivities = [];
  List<Map<String, dynamic>> _upcomingDeadlines = [];
  List<Map<String, dynamic>> _todaySchedule = [];
  List<Map<String, dynamic>> _tomorrowSchedule = [];
  List<Map<String, dynamic>> _todayTasks = [];
  bool _isLoading = true;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _loadDashboardData();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  // Method untuk reset database
  Future<void> _resetDatabase() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Tampilkan dialog progress
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return AlertDialog(
            title: const Text('Reset Database'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: const [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Sedang mereset database...'),
              ],
            ),
          );
        },
      );

      // Reset database
      await DatabaseHelper.instance.resetDatabase();

      // Tutup dialog progress
      if (mounted) Navigator.of(context).pop();

      // Tampilkan pesan sukses
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Database berhasil direset!'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            duration: const Duration(seconds: 3),
          ),
        );
      }

      // Muat ulang data
      await _loadDashboardData();
    } catch (e) {
      print('Error resetting database: $e');

      // Tutup dialog progress
      if (mounted) Navigator.of(context).pop();

      // Tampilkan pesan error
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mereset database: ${e.toString()}'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  Future<void> _loadDashboardData() async {
    setState(() => _isLoading = true);

    try {
      final db = await DatabaseHelper.instance.database.timeout(
        const Duration(seconds: 15), // Increased timeout to 15 seconds
        onTimeout: () {
          throw TimeoutException(
            'Database connection timeout',
            const Duration(seconds: 15),
          );
        },
      );
      // Hitung mata kuliah aktif
      final mataKuliahResult = await db.rawQuery('''
        SELECT COUNT(*) as count FROM mata_kuliah mk
        JOIN semester s ON mk.semester_id = s.id
        WHERE s.is_active = 1
      ''');

      // Hitung bimbingan skripsi aktif
      final bimbinganResult = await db.rawQuery('''
        SELECT COUNT(*) as count FROM bimbingan_skripsi
        WHERE status = 'Aktif'
      ''');

      // Hitung catatan belum selesai
      final catatanResult = await db.rawQuery('''
        SELECT COUNT(*) as count FROM catatan_pribadi
        WHERE selesai = 0
      ''');

      // Hitung total mahasiswa
      final mahasiswaResult = await db.rawQuery('''
        SELECT COUNT(DISTINCT m.id) as count 
        FROM mahasiswa m
        JOIN mata_kuliah_mahasiswa mkm ON m.id = mkm.mahasiswa_id
        JOIN mata_kuliah mk ON mkm.mata_kuliah_id = mk.id
        JOIN semester s ON mk.semester_id = s.id
        WHERE s.is_active = 1
      ''');

      // Load recent activities (recent log bimbingan)
      final recentActivitiesResult = await db.rawQuery('''
        SELECT lb.tanggal, lb.catatan, m.nama as nama_mahasiswa, 'bimbingan' as type
        FROM log_bimbingan lb
        JOIN bimbingan_skripsi bs ON lb.bimbingan_skripsi_id = bs.id
        JOIN mahasiswa m ON bs.mahasiswa_id = m.id
        ORDER BY lb.created_at DESC
        LIMIT 5
      ''');

      // Load upcoming deadlines from tugas_kelas and catatan
      final upcomingDeadlinesResult = await db.rawQuery('''
        SELECT 'tugas' as type, tk.judul as title, tk.deadline, mk.nama as context
        FROM tugas_kelas tk
        JOIN kelas k ON tk.kelas_id = k.id
        JOIN mata_kuliah mk ON k.mata_kuliah_id = mk.id
        WHERE tk.deadline IS NOT NULL AND datetime(tk.deadline) > datetime('now')
        UNION ALL
        SELECT 'catatan' as type, judul as title, deadline, 'Catatan Pribadi' as context
        FROM catatan_pribadi
        WHERE deadline IS NOT NULL AND datetime(deadline) > datetime('now') AND selesai = 0
        ORDER BY deadline ASC
        LIMIT 5
      ''');

      // Load today's and tomorrow's class schedule
      await _loadClassSchedule();

      // Load today's tasks
      await _loadTodayTasks();

      setState(() {
        _dashboardData = {
          'mata_kuliah': mataKuliahResult.first['count'] as int,
          'bimbingan': bimbinganResult.first['count'] as int,
          'catatan': catatanResult.first['count'] as int,
          'mahasiswa': mahasiswaResult.first['count'] as int,
        };
        _recentActivities = recentActivitiesResult;
        _upcomingDeadlines = upcomingDeadlinesResult;
        _isLoading = false;
      });

      _animationController.forward();
    } catch (e) {
      print('Dashboard loading error: $e');
      setState(() {
        _isLoading = false;
        // Set default empty data to prevent UI errors
        _dashboardData = {
          'mata_kuliah': 0,
          'bimbingan': 0,
          'catatan': 0,
          'mahasiswa': 0,
        };
        _recentActivities = [];
        _upcomingDeadlines = [];
        _todaySchedule = [];
        _tomorrowSchedule = [];
        _todayTasks = [];
      });

      if (mounted) {
        // Tampilkan dialog dengan opsi reset database
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (BuildContext context) {
            return AlertDialog(
              title: const Text('Masalah Database'),
              content: SingleChildScrollView(
                child: ListBody(
                  children: [
                    const Text(
                      'Terjadi masalah saat memuat data dari database.',
                    ),
                    const SizedBox(height: 8),
                    Text('Error: ${e.toString()}'),
                    const SizedBox(height: 16),
                    const Text('Apa yang ingin Anda lakukan?'),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  child: const Text('Reset Database'),
                  onPressed: () async {
                    Navigator.of(context).pop();
                    await _resetDatabase();
                  },
                ),
                TextButton(
                  child: const Text('Coba Lagi'),
                  onPressed: () {
                    Navigator.of(context).pop();
                    _loadDashboardData();
                  },
                ),
                TextButton(
                  child: const Text('Lanjutkan Tanpa Data'),
                  onPressed: () {
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Text(
                          'Aplikasi berjalan dengan data kosong.',
                        ),
                        backgroundColor: Colors.orange[400],
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        duration: const Duration(seconds: 3),
                      ),
                    );
                  },
                ),
              ],
            );
          },
        );
      }

      _animationController.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: _selectedIndex == 0 ? _buildDashboard() : _buildSelectedPage(),
      bottomNavigationBar: _buildModernBottomNav(),
    );
  }

  Widget _buildModernBottomNav() {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 20,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(25),
        child: BottomNavigationBar(
          elevation: 0,
          type: BottomNavigationBarType.fixed,
          currentIndex: _selectedIndex,
          selectedItemColor: Colors.white,
          unselectedItemColor: Colors.grey[600],
          showUnselectedLabels: false,
          backgroundColor: Colors.grey[900],
          selectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
          items: [
            _buildNavItem(Icons.dashboard_rounded, 'Dashboard', 0),
            _buildNavItem(Icons.school_rounded, 'Mata Kuliah', 1),
            _buildNavItem(Icons.people_rounded, 'Bimbingan', 2),
            _buildNavItem(Icons.science_rounded, 'Penelitian', 3),
            _buildNavItem(Icons.note_add_rounded, 'Catatan', 4),
          ],
          onTap: (index) {
            setState(() {
              _selectedIndex = index;
            });
          },
        ),
      ),
    );
  }

  BottomNavigationBarItem _buildNavItem(
    IconData icon,
    String label,
    int index,
  ) {
    final isSelected = _selectedIndex == index;
    return BottomNavigationBarItem(
      icon: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color:
              isSelected ? Theme.of(context).primaryColor : Colors.transparent,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Icon(icon, size: isSelected ? 24 : 20),
      ),
      label: isSelected ? label : '',
    );
  }

  Future<void> _loadClassSchedule() async {
    try {
      final db = await DatabaseHelper.instance.database.timeout(
        const Duration(seconds: 5),
        onTimeout: () {
          throw TimeoutException(
            'Database timeout in _loadClassSchedule',
            const Duration(seconds: 5),
          );
        },
      );
      final now = DateTime.now();
      final today = DateFormat('EEEE', 'id_ID').format(now).toLowerCase();
      final tomorrow =
          DateFormat(
            'EEEE',
            'id_ID',
          ).format(now.add(const Duration(days: 1))).toLowerCase();

      // Map English day names to Indonesian
      final dayMap = {
        'monday': 'senin',
        'tuesday': 'selasa',
        'wednesday': 'rabu',
        'thursday': 'kamis',
        'friday': 'jumat',
        'saturday': 'sabtu',
        'sunday': 'minggu',
      };

      final todayIndo = dayMap[today] ?? today;
      final tomorrowIndo = dayMap[tomorrow] ?? tomorrow;

      // Get today's schedule from jadwal_kelas table
      final todayResults = await db.rawQuery(
        '''
        SELECT k.nama as nama_kelas, jk.jam_mulai, jk.jam_selesai, jk.ruang, mk.nama as mata_kuliah
        FROM jadwal_kelas jk
        JOIN kelas k ON jk.kelas_id = k.id
        JOIN mata_kuliah mk ON k.mata_kuliah_id = mk.id
        JOIN semester s ON mk.semester_id = s.id
        WHERE LOWER(jk.hari) = ? AND s.is_active = 1
        ORDER BY jk.jam_mulai
      ''',
        [todayIndo],
      );

      // Get tomorrow's schedule from jadwal_kelas table
      final tomorrowResults = await db.rawQuery(
        '''
        SELECT k.nama as nama_kelas, jk.jam_mulai, jk.jam_selesai, jk.ruang, mk.nama as mata_kuliah
        FROM jadwal_kelas jk
        JOIN kelas k ON jk.kelas_id = k.id
        JOIN mata_kuliah mk ON k.mata_kuliah_id = mk.id
        JOIN semester s ON mk.semester_id = s.id
        WHERE LOWER(jk.hari) = ? AND s.is_active = 1
        ORDER BY jk.jam_mulai
      ''',
        [tomorrowIndo],
      );

      setState(() {
        _todaySchedule = todayResults;
        _tomorrowSchedule = tomorrowResults;
      });
    } catch (e) {
      print('Error loading class schedule: $e');
      setState(() {
        _todaySchedule = [];
        _tomorrowSchedule = [];
      });
    }
  }

  Future<void> _loadTodayTasks() async {
    try {
      final db = await DatabaseHelper.instance.database.timeout(
        const Duration(seconds: 5),
        onTimeout: () {
          throw TimeoutException(
            'Database timeout in _loadTodayTasks',
            const Duration(seconds: 5),
          );
        },
      );
      final today = DateFormat('yyyy-MM-dd').format(DateTime.now());

      final results = await db.rawQuery(
        '''
        SELECT tk.judul, tk.deskripsi, k.nama as nama_kelas, mk.nama as mata_kuliah
        FROM tugas_kelas tk
        JOIN kelas k ON tk.kelas_id = k.id
        JOIN mata_kuliah mk ON k.mata_kuliah_id = mk.id
        WHERE DATE(tk.deadline) = ?
        ORDER BY tk.deadline
      ''',
        [today],
      );

      setState(() {
        _todayTasks = results;
      });
    } catch (e) {
      print('Error loading today tasks: $e');
      setState(() {
        _todayTasks = [];
      });
    }
  }

  Widget _buildDashboard() {
    return RefreshIndicator(
      onRefresh: _loadDashboardData,
      color: Theme.of(context).primaryColor,
      child: CustomScrollView(
        slivers: [
          // Modern App Bar
          SliverAppBar(
            expandedHeight: 100,
            floating: false,
            pinned: true,
            elevation: 0,
            automaticallyImplyLeading: false,
            backgroundColor: Colors.transparent,
            flexibleSpace: FlexibleSpaceBar(
              title: const Text(
                'Dashboard',
                style: TextStyle(
                  color: Colors.black87,
                  fontWeight: FontWeight.bold,
                  fontSize: 28,
                ),
              ),
              titlePadding: const EdgeInsets.only(left: 20, bottom: 16),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Colors.grey[50]!, Colors.white.withOpacity(0.9)],
                  ),
                ),
              ),
            ),
            actions: [
              Container(
                margin: const EdgeInsets.only(right: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: IconButton(
                  icon: Icon(Icons.settings_rounded, color: Colors.grey[700]),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const AdminScreen(),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),

          // Content
          SliverToBoxAdapter(
            child:
                _isLoading
                    ? _buildLoadingWidget()
                    : FadeTransition(
                      opacity: _fadeAnimation,
                      child: _buildDashboardContent(),
                    ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingWidget() {
    return Container(
      height: 400,
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(strokeWidth: 3),
          const SizedBox(height: 20),
          Text(
            'Memuat data aplikasi...',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Mohon tunggu sebentar',
            style: TextStyle(fontSize: 14, color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardContent() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Hero Section
          _buildHeroSection(),
          const SizedBox(height: 32),

          // Stats Grid
          _buildStatsGrid(),
          const SizedBox(height: 32),

          // Quick Actions
          _buildQuickActionsSection(),
          const SizedBox(height: 32),

          // Schedule Reminders
          _buildScheduleReminders(),
          const SizedBox(height: 20),

          // Recent Activities & Deadlines
          _buildActivitiesAndDeadlines(),
          const SizedBox(height: 100), // Extra space for bottom nav
        ],
      ),
    );
  }

  Widget _buildHeroSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Theme.of(context).primaryColor,
            Theme.of(context).primaryColor.withOpacity(0.8),
          ],
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).primaryColor.withOpacity(0.3),
            spreadRadius: 0,
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.school_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Selamat Datang!',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.9),
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Kelola Aktivitas\nAkademik Anda',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _selectedIndex = 1;
              });
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Theme.of(context).primaryColor,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Mulai Sekarang'),
                SizedBox(width: 8),
                Icon(Icons.arrow_forward_rounded, size: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Statistik',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.grey[800],
          ),
        ),
        GridView.count(
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          crossAxisCount: 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 1.1,
          children: [
            _buildStatCard(
              title: 'Mata Kuliah',
              count: _dashboardData['mata_kuliah'] ?? 0,
              icon: Icons.school_rounded,
              gradient: [Colors.blue[400]!, Colors.blue[600]!],
              onTap: () => setState(() => _selectedIndex = 1),
            ),
            _buildStatCard(
              title: 'Bimbingan',
              count: _dashboardData['bimbingan'] ?? 0,
              icon: Icons.people_rounded,
              gradient: [Colors.green[400]!, Colors.green[600]!],
              onTap: () => setState(() => _selectedIndex = 2),
            ),
            _buildStatCard(
              title: 'Catatan',
              count: _dashboardData['catatan'] ?? 0,
              icon: Icons.note_rounded,
              gradient: [Colors.orange[400]!, Colors.orange[600]!],
              onTap: () => setState(() => _selectedIndex = 3),
            ),
            _buildStatCard(
              title: 'Mahasiswa',
              count: _dashboardData['mahasiswa'] ?? 0,
              icon: Icons.person_rounded,
              gradient: [Colors.purple[400]!, Colors.purple[600]!],
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required String title,
    required int count,
    required IconData icon,
    required List<Color> gradient,
    VoidCallback? onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradient,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: gradient[0].withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(child: Icon(icon, size: 28, color: Colors.white)),
                const SizedBox(height: 8),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      count.toString(),
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Flexible(
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withOpacity(0.9),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActionsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Aksi Cepat',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.grey[800],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildQuickActionCard(
                icon: Icons.add_circle_outline_rounded,
                label: 'Tambah\nMata Kuliah',
                color: Colors.blue,
                onTap: () => setState(() => _selectedIndex = 1),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildQuickActionCard(
                icon: Icons.people_alt_outlined,
                label: 'Tambah\nBimbingan',
                color: Colors.green,
                onTap: () => setState(() => _selectedIndex = 2),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildQuickActionCard(
                icon: Icons.note_add_outlined,
                label: 'Tambah\nCatatan',
                color: Colors.orange,
                onTap: () => setState(() => _selectedIndex = 3),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickActionCard({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Container(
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
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 24),
                ),
                const SizedBox(height: 12),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[700],
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildScheduleReminders() {
    return Column(
      children: [
        _buildModernActivityCard(
          title: 'Jadwal Hari Ini',
          icon: Icons.today_rounded,
          color: Colors.green,
          isEmpty: _todaySchedule.isEmpty,
          emptyMessage: 'Tidak ada kelas hari ini',
          items:
              _todaySchedule
                  .take(3)
                  .map((schedule) => _buildScheduleItem(schedule, true))
                  .toList(),
        ),
        const SizedBox(height: 20),
        _buildModernActivityCard(
          title: 'Jadwal Besok',
          icon: Icons.event_rounded,
          color: Colors.indigo,
          isEmpty: _tomorrowSchedule.isEmpty,
          emptyMessage: 'Tidak ada kelas besok',
          items:
              _tomorrowSchedule
                  .take(3)
                  .map((schedule) => _buildScheduleItem(schedule, false))
                  .toList(),
        ),
        const SizedBox(height: 20),
        _buildModernActivityCard(
          title: 'Tugas Hari Ini',
          icon: Icons.assignment_rounded,
          color: Colors.red,
          isEmpty: _todayTasks.isEmpty,
          emptyMessage: 'Tidak ada tugas hari ini',
          items:
              _todayTasks.take(3).map((task) => _buildTaskItem(task)).toList(),
        ),
      ],
    );
  }

  Widget _buildActivitiesAndDeadlines() {
    return Column(
      children: [
        _buildModernActivityCard(
          title: 'Aktivitas Terbaru',
          icon: Icons.history_rounded,
          color: Colors.blue,
          isEmpty: _recentActivities.isEmpty,
          emptyMessage: 'Belum ada aktivitas',
          items:
              _recentActivities
                  .take(3)
                  .map((activity) => _buildActivityItem(activity))
                  .toList(),
        ),
        const SizedBox(height: 20),
        _buildModernActivityCard(
          title: 'Deadline Terdekat',
          icon: Icons.schedule_rounded,
          color: Colors.orange,
          isEmpty: _upcomingDeadlines.isEmpty,
          emptyMessage: 'Tidak ada deadline',
          items:
              _upcomingDeadlines
                  .take(3)
                  .map((deadline) => _buildDeadlineItem(deadline))
                  .toList(),
        ),
      ],
    );
  }

  Widget _buildModernActivityCard({
    required String title,
    required IconData icon,
    required Color color,
    required bool isEmpty,
    required String emptyMessage,
    required List<Widget> items,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 15,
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
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              TextButton(
                onPressed: () {
                  if (title == 'Jadwal Hari Ini') {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const JadwalHariIniScreen(),
                      ),
                    );
                  } else if (title == 'Jadwal Besok') {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const JadwalBesokScreen(),
                      ),
                    );
                  } else if (title == 'Tugas Hari Ini') {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const TugasHariIniScreen(),
                      ),
                    );
                  } else if (title == 'Aktivitas Terbaru') {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const AktivitasTerbaruScreen(),
                      ),
                    );
                  } else if (title == 'Deadline Terdekat') {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const DeadlineTerdekatScreen(),
                      ),
                    );
                  }
                },
                child: const Text('Lihat Semua'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Icon(
                      Icons.inbox_rounded,
                      size: 48,
                      color: Colors.grey[300],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      emptyMessage,
                      style: TextStyle(color: Colors.grey[600], fontSize: 14),
                    ),
                  ],
                ),
              ),
            )
          else
            ...items,
        ],
      ),
    );
  }

  Widget _buildActivityItem(Map<String, dynamic> activity) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue[50],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.blue[100],
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              Icons.person_rounded,
              color: Colors.blue,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bimbingan ${activity['nama_mahasiswa']}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  activity['catatan'],
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleItem(Map<String, dynamic> schedule, bool isToday) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isToday ? Colors.green[50] : Colors.indigo[50],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isToday ? Colors.green[100] : Colors.indigo[100],
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(
              Icons.school_rounded,
              color: isToday ? Colors.green : Colors.indigo,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  schedule['nama_kelas'] ?? 'Kelas',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  '${schedule['jam_mulai']} - ${schedule['jam_selesai']} | ${schedule['ruang']}',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
                Text(
                  schedule['mata_kuliah'] ?? '',
                  style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskItem(Map<String, dynamic> task) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red[50],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.red[100],
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              Icons.assignment_rounded,
              color: Colors.red,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task['judul'] ?? 'Tugas',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  '${task['nama_kelas']} - ${task['mata_kuliah']}',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (task['deskripsi'] != null &&
                    task['deskripsi'].toString().isNotEmpty)
                  Text(
                    task['deskripsi'],
                    style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeadlineItem(Map<String, dynamic> deadline) {
    final deadlineDate = DateTime.parse(deadline['deadline']);
    final daysLeft = deadlineDate.difference(DateTime.now()).inDays;
    final isUrgent = daysLeft <= 3;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isUrgent ? Colors.red[50] : Colors.orange[50],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isUrgent ? Colors.red[100] : Colors.orange[100],
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(
              Icons.schedule_rounded,
              color: isUrgent ? Colors.red : Colors.orange,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  deadline['title'],
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  daysLeft > 0 ? '$daysLeft hari lagi' : 'Hari ini',
                  style: TextStyle(
                    fontSize: 12,
                    color: isUrgent ? Colors.red : Colors.orange,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedPage() {
    switch (_selectedIndex) {
      case 1:
        return const MataKuliahListScreen();
      case 2:
        return const BimbinganListScreen();
      case 3:
        return const PenelitianListScreen();
      case 4:
        return const CatatanTerjadwalScreen();
      default:
        return _buildDashboard();
    }
  }
}
