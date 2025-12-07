import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../helpers/database_helper.dart';
import '../../models/bimbingan_skripsi.dart';
import 'bimbingan_form_screen.dart';
import 'bimbingan_detail_screen.dart';

class BimbinganListScreen extends StatefulWidget {
  const BimbinganListScreen({super.key});

  @override
  State<BimbinganListScreen> createState() => _BimbinganListScreenState();
}

class _BimbinganListScreenState extends State<BimbinganListScreen>
    with TickerProviderStateMixin {
  List<BimbinganSkripsi> _bimbinganList = [];
  List<Map<String, dynamic>> _prodiList = [];
  List<Map<String, dynamic>> _angkatanList = [];
  bool _isLoading = true;
  String _selectedFilter = 'Semua';
  int? _selectedProdiId;
  int? _selectedAngkatanId;
  final TextEditingController _searchController = TextEditingController();
  final List<String> _filterOptions = ['Semua', 'Aktif', 'Tidak Aktif', 'Selesai'];
  final List<String> _tahapanOptions = ['Proposal', 'Seminar', 'Sidang'];

  late AnimationController _fadeController;
  late AnimationController _slideController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _loadInitialData();
  }

  void _setupAnimations() {
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    ));

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutCubic,
    ));
  }

  @override
  void dispose() {
    _searchController.dispose();
    _fadeController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    setState(() => _isLoading = true);
    try {
      final db = await DatabaseHelper.instance.database;
      
      // Load prodi list
      final prodiResult = await db.query('prodi', orderBy: 'nama');
      
      // Load angkatan list
      final angkatanResult = await db.query('angkatan', orderBy: 'tahun DESC');
      
      setState(() {
        _prodiList = prodiResult;
        _angkatanList = angkatanResult;
      });

      await _loadBimbingan();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    }
  }

  Future<void> _loadBimbingan() async {
    try {
      final result = await DatabaseHelper.instance.getBimbinganWithReminders();
      if (mounted) {
        setState(() {
          _bimbinganList = result.map((map) => BimbinganSkripsi.fromMap(map)).toList();
          _isLoading = false;
        });
        _fadeController.forward();
        _slideController.forward();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
        setState(() => _isLoading = false);
      }
    }
  }

  List<BimbinganSkripsi> get _filteredBimbingan {
    return _bimbinganList.where((b) {
      // Status filter
      if (_selectedFilter != 'Semua' && b.status != _selectedFilter) {
        return false;
      }

      // Prodi filter
      if (_selectedProdiId != null) {
        final prodiMatch = b.prodiId == _selectedProdiId;
        if (!prodiMatch) return false;
      }

      // Angkatan filter
      if (_selectedAngkatanId != null) {
        final angkatanMatch = b.angkatanId == _selectedAngkatanId;
        if (!angkatanMatch) return false;
      }

      // Search by name or NIM
      final searchQuery = _searchController.text.toLowerCase();
      if (searchQuery.isNotEmpty) {
        final nameMatch = b.namaMahasiswa?.toLowerCase().contains(searchQuery) ?? false;
        final nimMatch = b.nim?.toLowerCase().contains(searchQuery) ?? false;
        if (!nameMatch && !nimMatch) return false;
      }

      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            floating: true,
            pinned: true,
            elevation: 0,
            backgroundColor: Colors.blue.shade600,
            title: const Text(
              'Bimbingan Skripsi',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            actions: [
              Container(
                margin: const EdgeInsets.only(right: 16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: IconButton(
                  icon: const Icon(Icons.tune_rounded, color: Colors.white),
                  onPressed: _showFilterBottomSheet,
                ),
              ),
            ],
          ),
        ],
        body: _isLoading
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.blue.shade600),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Memuat data...',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              )
            : RefreshIndicator(
                onRefresh: _loadBimbingan,
                color: Colors.blue.shade600,
                backgroundColor: Colors.white,
                child: Column(
                  children: [
                    _buildSearchBar(),
                    Expanded(
                      child: _filteredBimbingan.isEmpty
                          ? _buildEmptyState()
                          : FadeTransition(
                              opacity: _fadeAnimation,
                              child: SlideTransition(
                                position: _slideAnimation,
                                child: ListView.builder(
                                  padding: const EdgeInsets.all(20),
                                  itemCount: _filteredBimbingan.length,
                                  itemBuilder: (context, index) {
                                    final bimbingan = _filteredBimbingan[index];
                                    return TweenAnimationBuilder(
                                      duration: Duration(milliseconds: 300 + (index * 100)),
                                      tween: Tween<double>(begin: 0, end: 1),
                                      builder: (context, double value, child) {
                                        return Transform.translate(
                                          offset: Offset(0, 50 * (1 - value)),
                                          child: Opacity(
                                            opacity: value,
                                            child: _buildBimbinganCard(bimbingan),
                                          ),
                                        );
                                      },
                                    );
                                  },
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const BimbinganFormScreen(),
            ),
          );
          if (result == true) {
            _loadBimbingan();
          }
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Bimbingan'),
        backgroundColor: Colors.blue.shade600,
        foregroundColor: Colors.white,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      margin: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Cari mahasiswa...',
          hintStyle: TextStyle(color: Colors.grey[500]),
          prefixIcon: Icon(Icons.search_rounded, color: Colors.grey[500]),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: Colors.transparent,
          contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        ),
        onChanged: (value) => setState(() {}),
      ),
    );
  }

  Widget _buildBimbinganCard(BimbinganSkripsi bimbingan) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _navigateToBimbinganDetail(bimbingan),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildProgressAvatar(bimbingan),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            bimbingan.namaMahasiswa ?? 'Unknown',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            bimbingan.nim ?? '-',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.blue.shade200),
                            ),
                            child: Text(
                              '${bimbingan.prodiNama ?? '-'} (${bimbingan.angkatanTahun?.toString() ?? '-'})',
                              style: TextStyle(
                                color: Colors.blue.shade700,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    bimbingan.judulSkripsi,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.4,
                      color: Colors.grey.shade800,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _buildStatusChip(bimbingan.status),
                    const SizedBox(width: 8),
                    _buildTahapanChip(bimbingan.tahapan ?? 'Unknown'),
                  ],
                ),
                if (bimbingan.lastBimbinganDate != null) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.calendar_today_rounded,
                          size: 16,
                          color: Colors.orange.shade700,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Terakhir: ${DateFormat('dd MMM yyyy').format(
                          DateTime.parse(bimbingan.lastBimbinganDate!),
                        )}',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProgressAvatar(BimbinganSkripsi bimbingan) {
    return Stack(
      children: [
        Container(
          width: 70,
          height: 70,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                _getProgressColor(bimbingan.progressRatio),
                _getProgressColor(bimbingan.progressRatio).withOpacity(0.7),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: _getProgressColor(bimbingan.progressRatio).withOpacity(0.4),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Center(
            child: Text(
              '${(bimbingan.progressRatio * 100).round()}%',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        if (bimbingan.needsReminder)
          Positioned(
            right: 0,
            top: 0,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.red.shade500,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.red.shade500.withOpacity(0.4),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(
                Icons.notifications_active_rounded,
                color: Colors.white,
                size: 14,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildStatusChip(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: _getStatusColor(status),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _getStatusColor(status).withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        status,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildTahapanChip(String tahapan) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Text(
        tahapan,
        style: TextStyle(
          color: Colors.blue.shade700,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.school_outlined,
              size: 60,
              color: Colors.grey[400],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            _selectedFilter == 'Semua' &&
                    _selectedProdiId == null &&
                    _selectedAngkatanId == null &&
                    _searchController.text.isEmpty
                ? 'Belum ada mahasiswa bimbingan'
                : 'Tidak ada mahasiswa bimbingan yang sesuai filter',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          if (_selectedFilter == 'Semua' &&
              _selectedProdiId == null &&
              _selectedAngkatanId == null &&
              _searchController.text.isEmpty)
            Text(
              'Tap tombol + untuk menambah mahasiswa bimbingan',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[500],
              ),
              textAlign: TextAlign.center,
            ),
        ],
      ),
    );
  }

  void _showFilterBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        margin: const EdgeInsets.only(top: 100),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: StatefulBuilder(
          builder: (context, setState) => Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Filter Bimbingan',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: Colors.grey[800],
                  ),
                ),
                const SizedBox(height: 24),
                _buildFilterDropdown(
                  'Status',
                  _selectedFilter,
                  _filterOptions.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                  (value) {
                    setState(() => _selectedFilter = value!);
                    if (mounted) this.setState(() {});
                  },
                ),
                const SizedBox(height: 16),
                _buildFilterDropdown(
                  'Program Studi',
                  _selectedProdiId,
                  [
                    const DropdownMenuItem(value: null, child: Text('Semua Prodi')),
                    ..._prodiList.map((prodi) => DropdownMenuItem(
                          value: prodi['id'] as int,
                          child: Text(prodi['nama'] as String),
                        )),
                  ],
                  (value) {
                    setState(() => _selectedProdiId = value);
                    if (mounted) this.setState(() {});
                  },
                ),
                const SizedBox(height: 16),
                _buildFilterDropdown(
                  'Angkatan',
                  _selectedAngkatanId,
                  [
                    const DropdownMenuItem(value: null, child: Text('Semua Angkatan')),
                    ..._angkatanList.map((angkatan) => DropdownMenuItem(
                          value: angkatan['id'] as int,
                          child: Text(angkatan['tahun'].toString()),
                        )),
                  ],
                  (value) {
                    setState(() => _selectedAngkatanId = value);
                    if (mounted) this.setState(() {});
                  },
                ),
                const SizedBox(height: 32),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          setState(() {
                            _selectedFilter = 'Semua';
                            _selectedProdiId = null;
                            _selectedAngkatanId = null;
                          });
                          if (mounted) this.setState(() {});
                        },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Reset Filter'),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          backgroundColor: Colors.blue.shade600,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Terapkan',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterDropdown<T>(
    String label,
    T? value,
    List<DropdownMenuItem<T>> items,
    Function(T?) onChanged,
  ) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: DropdownButtonFormField<T>(
        value: value,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: Colors.grey.shade50,
        ),
        items: items,
        onChanged: onChanged,
      ),
    );
  }

  void _navigateToBimbinganDetail(BimbinganSkripsi bimbingan) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BimbinganDetailScreen(
          bimbinganId: bimbingan.id!,
        ),
      ),
    );
    if (result == true) {
      _loadBimbingan();
    }
  }

  Color _getProgressColor(double progress) {
    if (progress >= 0.8) return Colors.green.shade500;
    if (progress >= 0.5) return Colors.orange.shade500;
    return Colors.red.shade500;
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Aktif':
        return Colors.green.shade500;
      case 'Tidak Aktif':
        return Colors.red.shade500;
      case 'Selesai':
        return Colors.blue.shade500;
      default:
        return Colors.grey.shade500;
    }
  }
}