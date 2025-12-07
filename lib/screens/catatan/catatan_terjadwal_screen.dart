import 'package:flutter/material.dart';
import '../../helpers/database_helper.dart';
import '../../models/catatan_terjadwal.dart';
import 'tambah_catatan_terjadwal_screen.dart';
import 'detail_catatan_terjadwal_screen.dart';

class CatatanTerjadwalScreen extends StatefulWidget {
  const CatatanTerjadwalScreen({Key? key}) : super(key: key);

  @override
  State<CatatanTerjadwalScreen> createState() => _CatatanTerjadwalScreenState();
}

class _CatatanTerjadwalScreenState extends State<CatatanTerjadwalScreen> {
  final DatabaseHelper _databaseHelper = DatabaseHelper();
  List<CatatanTerjadwal> _catatanList = [];
  List<String> _kategoriList = [];
  String _selectedKategori = 'Semua';
  bool _showOnlyBelumSelesai = false;
  bool _isLoading = true;
  Map<String, int> _statistik = {};

  @override
  void initState() {
    super.initState();
    _loadData();
    _generateLoopingCatatanIfNeeded();
  }
  
  Future<void> _generateLoopingCatatanIfNeeded() async {
    try {
      await _databaseHelper.generateLoopingCatatan();
    } catch (e) {
      // Silent fail - don't show error to user for background process
      print('Error generating looping catatan: $e');
    }
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Load kategori
      final kategori = await _databaseHelper.getKategoriCatatanTerjadwal();
      _kategoriList = ['Semua', ...kategori];

      // Load statistik
      _statistik = await _databaseHelper.getStatistikCatatanTerjadwal();

      // Load catatan
      await _loadCatatan();
    } catch (e) {
      print('Error loading data: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadCatatan() async {
    List<Map<String, dynamic>> catatanData;

    if (_showOnlyBelumSelesai) {
      catatanData = await _databaseHelper.getCatatanTerjadwalBelumSelesai();
    } else if (_selectedKategori == 'Semua') {
      catatanData = await _databaseHelper.getAllCatatanTerjadwal();
    } else {
      catatanData = await _databaseHelper.getCatatanTerjadwalByKategori(_selectedKategori);
    }

    setState(() {
      _catatanList = catatanData.map((data) => CatatanTerjadwal.fromMap(data)).toList();
    });
  }

  Future<void> _toggleSelesai(int id) async {
    await _databaseHelper.toggleSelesaiCatatanTerjadwal(id);
    _loadData();
  }

  Future<void> _deleteCatatan(int id) async {
    // Check if this is a parent note with looping
    final catatan = _catatanList.firstWhere((c) => c.id == id);
    final isLoopingParent = catatan.isLooping && catatan.parentId == null;
    
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konfirmasi'),
        content: Text(isLoopingParent 
            ? 'Apakah Anda yakin ingin menghapus catatan ini? Semua catatan berulang yang terkait juga akan dihapus.'
            : 'Apakah Anda yakin ingin menghapus catatan ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      if (isLoopingParent) {
        await _databaseHelper.deleteCatatanTerjadwalWithChildren(id);
      } else {
        await _databaseHelper.deleteCatatanTerjadwal(id);
      }
      _loadData();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isLoopingParent 
              ? 'Catatan dan semua pengulangan berhasil dihapus'
              : 'Catatan berhasil dihapus'),
        ),
      );
    }
  }

  Color _getKategoriColor(String kategori) {
    switch (kategori.toLowerCase()) {
      case 'belanja':
        return Colors.green;
      case 'anak':
      case 'jadwal anak':
        return Colors.blue;
      case 'acara':
      case 'acara penting':
        return Colors.orange;
      case 'harian':
      case 'to-do harian':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  IconData _getKategoriIcon(String kategori) {
    switch (kategori.toLowerCase()) {
      case 'belanja':
        return Icons.shopping_cart;
      case 'anak':
      case 'jadwal anak':
        return Icons.child_care;
      case 'acara':
      case 'acara penting':
        return Icons.event;
      case 'harian':
      case 'to-do harian':
        return Icons.checklist;
      default:
        return Icons.note;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text(
          'Catatan Terjadwal',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        backgroundColor: const Color(0xFF667eea),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            onPressed: _loadData,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                children: [

                      // Statistik Cards
                      Container(
                        margin: const EdgeInsets.all(20),
                        child: Row(
                          children: [
                            Expanded(child: _buildModernStatCard('Total', _statistik['total'] ?? 0, const Color(0xFF667eea), Icons.notes_rounded)),
                            const SizedBox(width: 12),
                            Expanded(child: _buildModernStatCard('Selesai', _statistik['selesai'] ?? 0, const Color(0xFF4CAF50), Icons.check_circle_rounded)),
                          ],
                        ),
                      ),
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 20),
                        child: Row(
                          children: [
                            Expanded(child: _buildModernStatCard('Belum', _statistik['belum_selesai'] ?? 0, const Color(0xFFFF9800), Icons.pending_rounded)),
                            const SizedBox(width: 12),
                            Expanded(child: _buildModernStatCard('Hari Ini', _statistik['hari_ini'] ?? 0, const Color(0xFFE91E63), Icons.today_rounded)),
                          ],
                        ),
                      ),
                      // Filter Section
                      Container(
                        margin: const EdgeInsets.all(20),
                        padding: const EdgeInsets.all(20),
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
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Filter & Pencarian',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF2D3748),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade50,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: Colors.grey.shade200),
                                    ),
                                    child: DropdownButtonFormField<String>(
                                      value: _selectedKategori,
                                      decoration: const InputDecoration(
                                        labelText: 'Kategori',
                                        border: InputBorder.none,
                                        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                        labelStyle: TextStyle(color: Color(0xFF667eea)),
                                      ),
                                      items: _kategoriList.map((kategori) {
                                        return DropdownMenuItem(
                                          value: kategori,
                                          child: Text(kategori),
                                        );
                                      }).toList(),
                                      onChanged: (value) {
                                        setState(() {
                                          _selectedKategori = value!;
                                        });
                                        _loadCatatan();
                                      },
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                FilterChip(
                                  label: const Text('Belum Selesai'),
                                  selected: _showOnlyBelumSelesai,
                                  selectedColor: const Color(0xFF667eea).withOpacity(0.2),
                                  checkmarkColor: const Color(0xFF667eea),
                                  backgroundColor: Colors.grey.shade100,
                                  side: BorderSide(
                                    color: _showOnlyBelumSelesai ? const Color(0xFF667eea) : Colors.grey.shade300,
                                  ),
                                  onSelected: (selected) {
                                    setState(() {
                                      _showOnlyBelumSelesai = selected;
                                    });
                                    _loadCatatan();
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                  // List Catatan
                  _catatanList.isEmpty
                      ? Container(
                          height: 300,
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(24),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF667eea).withOpacity(0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.note_add_rounded,
                                    size: 64,
                                    color: Color(0xFF667eea),
                                  ),
                                ),
                                const SizedBox(height: 24),
                                const Text(
                                  'Belum ada catatan',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF2D3748),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Tap tombol + untuk menambah catatan baru',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _catatanList.length,
                            itemBuilder: (context, index) {
                              final catatan = _catatanList[index];
                              return _buildModernCatatanCard(catatan);
                            },
                          ),
                        ),
                ],
              ),
            ),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF667eea),
              Color(0xFF764ba2),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF667eea).withOpacity(0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: FloatingActionButton(
          onPressed: () async {
            final result = await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const TambahCatatanTerjadwalScreen(),
              ),
            );
            if (result == true) {
              _loadData();
            }
          },
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
        ),
      ),
    );
  }

  Widget _buildModernStatCard(String label, int value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
              Text(
                value.toString(),
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModernCatatanCard(CatatanTerjadwal catatan) {
    final kategoriColor = _getKategoriColor(catatan.kategori);
    final kategoriIcon = _getKategoriIcon(catatan.kategori);
    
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
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () async {
            final result = await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => DetailCatatanTerjadwalScreen(catatan: catatan),
              ),
            );
            if (result == true) {
              _loadData();
            }
          },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            kategoriColor.withOpacity(0.1),
                            kategoriColor.withOpacity(0.05),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: kategoriColor.withOpacity(0.2),
                          width: 1,
                        ),
                      ),
                      child: Icon(
                        kategoriIcon,
                        color: kategoriColor,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  catatan.judul,
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    decoration: catatan.isSelesai ? TextDecoration.lineThrough : null,
                                    color: catatan.isSelesai ? Colors.grey.shade500 : const Color(0xFF2D3748),
                                  ),
                                ),
                              ),
                              if (catatan.isLooping && catatan.parentId == null) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF667eea).withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: const Color(0xFF667eea).withOpacity(0.3),
                                      width: 1,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.repeat_rounded,
                                        size: 12,
                                        color: const Color(0xFF667eea),
                                      ),
                                      const SizedBox(width: 2),
                                      Text(
                                        catatan.loopType == 'daily' ? 'Harian' :
                                        catatan.loopType == 'weekly' ? 'Mingguan' :
                                        catatan.loopType == 'monthly' ? 'Bulanan' : 'Loop',
                                        style: const TextStyle(
                                          fontSize: 10,
                                          color: Color(0xFF667eea),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              if (catatan.parentId != null) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: Colors.orange.withOpacity(0.3),
                                      width: 1,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.auto_awesome_rounded,
                                        size: 12,
                                        color: Colors.orange,
                                      ),
                                      const SizedBox(width: 2),
                                      Text(
                                        'Auto',
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: Colors.orange,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                                colors: [
                                  kategoriColor.withOpacity(0.1),
                                  kategoriColor.withOpacity(0.05),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: kategoriColor.withOpacity(0.3),
                                width: 1,
                              ),
                            ),
                            child: Text(
                              catatan.kategori,
                              style: TextStyle(
                                fontSize: 12,
                                color: kategoriColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: catatan.isSelesai 
                            ? const Color(0xFF4CAF50).withOpacity(0.1)
                            : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: IconButton(
                        icon: Icon(
                          catatan.isSelesai ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                          color: catatan.isSelesai ? const Color(0xFF4CAF50) : Colors.grey.shade400,
                          size: 28,
                        ),
                        onPressed: () => _toggleSelesai(catatan.id!),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: PopupMenuButton(
                        icon: Icon(
                          Icons.more_vert_rounded,
                          color: Colors.grey.shade600,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        itemBuilder: (context) => [
                          PopupMenuItem(
                            value: 'edit',
                            child: Row(
                              children: [
                                Icon(Icons.edit_rounded, size: 20, color: Colors.grey.shade700),
                                const SizedBox(width: 12),
                                const Text('Edit'),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                const Icon(Icons.delete_rounded, size: 20, color: Colors.red),
                                const SizedBox(width: 12),
                                const Text('Hapus', style: TextStyle(color: Colors.red)),
                              ],
                            ),
                          ),
                        ],
                        onSelected: (value) async {
                          if (value == 'edit') {
                            final result = await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => TambahCatatanTerjadwalScreen(catatan: catatan),
                              ),
                            );
                            if (result == true) {
                              _loadData();
                            }
                          } else if (value == 'delete') {
                            _deleteCatatan(catatan.id!);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  catatan.isi,
                  style: TextStyle(
                    fontSize: 15,
                    color: catatan.isSelesai ? Colors.grey.shade500 : const Color(0xFF64748B),
                    decoration: catatan.isSelesai ? TextDecoration.lineThrough : null,
                    height: 1.5,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                if (catatan.tanggal != null || catatan.waktuPengingat != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Row(
                      children: [
                        if (catatan.tanggal != null) ...[
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: const Color(0xFF667eea).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.calendar_today_rounded,
                              size: 16,
                              color: Color(0xFF667eea),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            catatan.tanggal!,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                        if (catatan.tanggal != null && catatan.waktuPengingat != null)
                          Container(
                            margin: const EdgeInsets.symmetric(horizontal: 12),
                            width: 1,
                            height: 16,
                            color: Colors.grey.shade300,
                          ),
                        if (catatan.waktuPengingat != null) ...[
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE91E63).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.access_time_rounded,
                              size: 16,
                              color: Color(0xFFE91E63),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            catatan.waktuPengingat!,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}