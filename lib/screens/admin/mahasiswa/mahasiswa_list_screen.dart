import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import '../../../helpers/database_helper.dart';
import '../../../models/mahasiswa.dart';
import 'mahasiswa_form_screen.dart';

class MahasiswaListScreen extends StatefulWidget {
  const MahasiswaListScreen({super.key});

  @override
  State<MahasiswaListScreen> createState() => _MahasiswaListScreenState();
}

class _MahasiswaListScreenState extends State<MahasiswaListScreen> with SingleTickerProviderStateMixin {
  List<Mahasiswa> _mahasiswaList = [];
  bool _isLoading = true;
  String _searchQuery = '';
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _loadMahasiswaList();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadMahasiswaList() async {
    setState(() => _isLoading = true);
    try {
      final db = await DatabaseHelper.instance.database;
      final mahasiswaData = await db.rawQuery('''
        SELECT m.*, p.nama as nama_prodi, a.tahun as tahun_angkatan 
        FROM mahasiswa m 
        LEFT JOIN prodi p ON m.prodi_id = p.id 
        LEFT JOIN angkatan a ON m.angkatan_id = a.id 
        ORDER BY m.nama
      ''');
      setState(() {
        _mahasiswaList = mahasiswaData.map((e) => Mahasiswa.fromMap(e)).toList();
        _isLoading = false;
      });
      _animationController.forward();
    } catch (e) {
      setState(() => _isLoading = false);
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

  Future<void> _deleteMahasiswa(Mahasiswa mahasiswa) async {
    // Check if mahasiswa is used in mata_kuliah_mahasiswa
    final db = await DatabaseHelper.instance.database;
    final mataKuliahCount = Sqflite.firstIntValue(await db.rawQuery(
      'SELECT COUNT(*) FROM mata_kuliah_mahasiswa WHERE mahasiswa_id = ?',
      [mahasiswa.id],
    ));

    if (mataKuliahCount! > 0) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Mahasiswa tidak dapat dihapus karena masih terdaftar dalam mata kuliah'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    // If not used, proceed with deletion
    try {
      await db.delete(
        'mahasiswa',
        where: 'id = ?',
        whereArgs: [mahasiswa.id],
      );
      _loadMahasiswaList();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Mahasiswa berhasil dihapus'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  List<Mahasiswa> get _filteredMahasiswaList {
    if (_searchQuery.isEmpty) {
      return _mahasiswaList;
    }
    return _mahasiswaList.where((mahasiswa) {
      return mahasiswa.nama.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          mahasiswa.nim.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          (mahasiswa.namaProdi?.toLowerCase() ?? '').contains(_searchQuery.toLowerCase()) ||
          (mahasiswa.tahunAngkatan?.toString() ?? '').contains(_searchQuery);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: RefreshIndicator(
        onRefresh: _loadMahasiswaList,
        child: CustomScrollView(
          slivers: [
            _buildAppBar(),
            SliverToBoxAdapter(
              child: _isLoading
                  ? const Center(child: Padding(
                      padding: EdgeInsets.only(top: 100),
                      child: CircularProgressIndicator(),
                    ))
                  : _filteredMahasiswaList.isEmpty
                      ? _buildEmptyState()
                      : _buildMahasiswaContent(),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const MahasiswaFormScreen(),
            ),
          );
          if (result == true) {
            _loadMahasiswaList();
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('Tambah Mahasiswa'),
        backgroundColor: Theme.of(context).primaryColor,
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      floating: true,
      pinned: true,
      title: const Text('Mahasiswa'),
      actions: [
        IconButton(
          icon: const Icon(Icons.search),
          onPressed: () {
            showSearch(
              context: context,
              delegate: _MahasiswaSearchDelegate(_mahasiswaList, (query) {
                setState(() {
                  _searchQuery = query;
                });
              }),
            );
          },
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: TextField(
            onChanged: (value) {
              setState(() {
                _searchQuery = value;
              });
            },
            decoration: InputDecoration(
              hintText: 'Cari mahasiswa...',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(top: 100),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.person_outline_rounded,
              size: 80,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              _searchQuery.isEmpty
                  ? 'Belum ada mahasiswa'
                  : 'Tidak ada mahasiswa yang sesuai',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _searchQuery.isEmpty
                  ? 'Tambahkan mahasiswa baru untuk mulai mengelola data mahasiswa'
                  : 'Coba kata kunci pencarian yang lain',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 24),
            if (_searchQuery.isEmpty)
              ElevatedButton.icon(
                onPressed: () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const MahasiswaFormScreen(),
                    ),
                  );
                  if (result == true) {
                    _loadMahasiswaList();
                  }
                },
                icon: const Icon(Icons.add),
                label: const Text('Tambah Mahasiswa'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).primaryColor,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMahasiswaContent() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStatisticsSection(),
          const SizedBox(height: 24),
          const Text(
            'Daftar Mahasiswa',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _filteredMahasiswaList.length,
            itemBuilder: (context, index) {
              final mahasiswa = _filteredMahasiswaList[index];
              return _buildMahasiswaCard(mahasiswa, index);
            },
          ),
          const SizedBox(height: 80), // Space for FAB
        ],
      ),
    );
  }

  Widget _buildStatisticsSection() {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: Theme.of(context).primaryColor.withOpacity(0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Statistik Mahasiswa',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _buildStatItem(
                  'Total Mahasiswa',
                  _mahasiswaList.length.toString(),
                  Icons.people_rounded,
                  Colors.blue,
                ),
                const SizedBox(width: 16),
                _buildStatItem(
                  'Program Studi',
                  _getUniqueProdiCount().toString(),
                  Icons.school_rounded,
                  Colors.green,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  int _getUniqueProdiCount() {
    if (_mahasiswaList.isEmpty) return 0;
    final prodiIds = _mahasiswaList.map((m) => m.prodiId).toSet();
    return prodiIds.length;
  }

  Widget _buildStatItem(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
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
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMahasiswaCard(Mahasiswa mahasiswa, int index) {
    final animation = CurvedAnimation(
      parent: _animationController,
      curve: Interval(
        (1 / _filteredMahasiswaList.length) * index,
        1.0,
        curve: Curves.easeOut,
      ),
    );

    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.2),
          end: Offset.zero,
        ).animate(animation),
        child: Card(
          margin: const EdgeInsets.only(bottom: 12),
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Colors.blue.withOpacity(0.1),
                      radius: 24,
                      child: Text(
                        mahasiswa.nama.substring(0, 1).toUpperCase(),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            mahasiswa.nama,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            mahasiswa.nim,
                            style: TextStyle(
                              color: Colors.grey[600],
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
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          mahasiswa.namaProdi ?? 'Program Studi tidak ditemukan',
                          style: const TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Angkatan ${mahasiswa.tahunAngkatan ?? "?"}',
                        style: const TextStyle(
                          color: Colors.orange,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                if (mahasiswa.email != null || mahasiswa.noHp != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Row(
                      children: [
                        if (mahasiswa.email != null)
                          Expanded(
                            child: Row(
                              children: [
                                const Icon(Icons.email, size: 16, color: Colors.grey),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    mahasiswa.email!,
                                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (mahasiswa.email != null && mahasiswa.noHp != null)
                          const SizedBox(width: 16),
                        if (mahasiswa.noHp != null)
                          Expanded(
                            child: Row(
                              children: [
                                const Icon(Icons.phone, size: 16, color: Colors.grey),
                                const SizedBox(width: 4),
                                Text(
                                  mahasiswa.noHp!,
                                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () async {
                        final result = await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => MahasiswaFormScreen(mahasiswa: mahasiswa),
                          ),
                        );
                        if (result == true) {
                          _loadMahasiswaList();
                        }
                      },
                      icon: const Icon(Icons.edit, size: 16),
                      label: const Text('Edit'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.blue,
                        side: const BorderSide(color: Colors.blue),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Konfirmasi'),
                            content: const Text('Apakah Anda yakin ingin menghapus mahasiswa ini?'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('Batal'),
                              ),
                              TextButton(
                                onPressed: () {
                                  Navigator.pop(context);
                                  _deleteMahasiswa(mahasiswa);
                                },
                                style: TextButton.styleFrom(foregroundColor: Colors.red),
                                child: const Text('Hapus'),
                              ),
                            ],
                          ),
                        );
                      },
                      icon: const Icon(Icons.delete, size: 16),
                      label: const Text('Hapus'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MahasiswaSearchDelegate extends SearchDelegate<String> {
  final List<Mahasiswa> mahasiswaList;
  final Function(String) onSearch;

  _MahasiswaSearchDelegate(this.mahasiswaList, this.onSearch);

  @override
  List<Widget> buildActions(BuildContext context) {
    return [
      IconButton(
        icon: const Icon(Icons.clear),
        onPressed: () {
          query = '';
          showSuggestions(context);
        },
      ),
    ];
  }

  @override
  Widget buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () {
        close(context, '');
      },
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    onSearch(query);
    return Container(); // Results will be shown in the main screen
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    final suggestionList = query.isEmpty
        ? []
        : mahasiswaList.where((mahasiswa) {
            return mahasiswa.nama.toLowerCase().contains(query.toLowerCase()) ||
                mahasiswa.nim.toLowerCase().contains(query.toLowerCase()) ||
                (mahasiswa.namaProdi?.toLowerCase() ?? '').contains(query.toLowerCase()) ||
                (mahasiswa.tahunAngkatan?.toString() ?? '').contains(query);
          }).toList();

    return ListView.builder(
      itemCount: suggestionList.length,
      itemBuilder: (context, index) {
        final mahasiswa = suggestionList[index];
        return ListTile(
          leading: CircleAvatar(
            backgroundColor: Colors.blue.withOpacity(0.1),
            child: Text(
              mahasiswa.nama.substring(0, 1).toUpperCase(),
              style: const TextStyle(color: Colors.blue),
            ),
          ),
          title: Text(mahasiswa.nama),
          subtitle: Text('${mahasiswa.nim} - ${mahasiswa.namaProdi ?? "Program Studi tidak ditemukan"} - Angkatan ${mahasiswa.tahunAngkatan ?? "?"}'),
          onTap: () {
            query = mahasiswa.nama;
            onSearch(query);
            close(context, query);
          },
        );
      },
    );
  }
}