import 'package:flutter/material.dart';
import '../../helpers/database_helper.dart';
import '../../models/penelitian.dart';
import 'penelitian_form_screen.dart';
import 'tahap_penelitian_screen.dart';
import 'catatan_penelitian_screen.dart';
import 'dokumen_penelitian_screen.dart';
import 'package:intl/intl.dart';

class PenelitianDetailScreen extends StatefulWidget {
  final int penelitianId;

  const PenelitianDetailScreen({super.key, required this.penelitianId});

  @override
  State<PenelitianDetailScreen> createState() => _PenelitianDetailScreenState();
}

class _PenelitianDetailScreenState extends State<PenelitianDetailScreen> {
  Penelitian? _penelitian;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPenelitian();
  }

  Future<void> _loadPenelitian() async {
    setState(() => _isLoading = true);
    
    final db = await DatabaseHelper.instance.database;
    final result = await db.query(
      'penelitian',
      where: 'id = ?',
      whereArgs: [widget.penelitianId],
    );

    if (result.isNotEmpty) {
      setState(() {
        _penelitian = Penelitian.fromMap(result.first);
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_penelitian?.judul ?? 'Detail Penelitian'),
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 2,
        actions: [
          if (_penelitian != null)
            IconButton(
              icon: const Icon(Icons.edit),
              tooltip: 'Edit Penelitian',
              onPressed: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => PenelitianFormScreen(
                      penelitian: _penelitian,
                    ),
                  ),
                );
                if (result == true) {
                  _loadPenelitian();
                }
              },
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _penelitian == null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.search_off_rounded,
                        size: 64,
                        color: Colors.grey,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Penelitian tidak ditemukan',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: Colors.grey[700],
                            ),
                      ),
                    ],
                  ),
                )
              : _buildContent(),
    );
  }

  Widget _buildContent() {
    // Format tanggal
    String createdDate = '';
    if (_penelitian!.createdAt != null) {
      try {
        final date = DateTime.parse(_penelitian!.createdAt!);
        createdDate = DateFormat('dd MMMM yyyy', 'id_ID').format(date);
      } catch (e) {
        createdDate = _penelitian!.createdAt!;
      }
    }
    
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Card dengan Hero Animation
                Hero(
                  tag: 'penelitian-${_penelitian!.id}',
                  child: Material(
                    elevation: 4,
                    shadowColor: Colors.black26,
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            _getProgressColor(_penelitian!.progress).withOpacity(0.8),
                            _getProgressColor(_penelitian!.progress).withOpacity(0.6),
                          ],
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  _penelitian!.judul,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.3),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  _penelitian!.status,
                                  style: TextStyle(
                                    color: _getStatusTextColor(_penelitian!.status),
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Progress: ${_penelitian!.progress}%',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: _penelitian!.progress / 100,
                              backgroundColor: Colors.white.withOpacity(0.3),
                              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                              minHeight: 8,
                            ),
                          ),
                          if (createdDate.isNotEmpty) ...[                            const SizedBox(height: 16),
                            Text(
                              'Dibuat: $createdDate',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.8),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // Informasi Detail
                Card(
                  elevation: 2,
                  shadowColor: Colors.black12,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.info_outline, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'Informasi Detail',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 24),
                        
                        if (_penelitian!.deskripsi != null && _penelitian!.deskripsi!.isNotEmpty) ...[                          Text(
                            'Deskripsi',
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              color: Colors.grey[700],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.grey[100],
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(_penelitian!.deskripsi!),
                          ),
                          const SizedBox(height: 16),
                        ],
                        
                        if (_penelitian!.target != null && _penelitian!.target!.isNotEmpty) ...[                          Text(
                            'Target',
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              color: Colors.grey[700],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.grey[100],
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(_penelitian!.target!),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // Menu Aksi
                Text(
                  'Kelola Penelitian',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                
                // Tahapan Penelitian Card
                _buildActionCard(
                  icon: Icons.checklist_rounded,
                  title: 'Tahapan Penelitian',
                  subtitle: 'Kelola tahapan dan progress penelitian',
                  color: Colors.indigo,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => TahapPenelitianScreen(
                          penelitian: _penelitian!,
                        ),
                      ),
                    ).then((_) => _loadPenelitian());
                  },
                ),
                
                const SizedBox(height: 12),
                
                // Catatan Progress Card
                _buildActionCard(
                  icon: Icons.note_alt_rounded,
                  title: 'Catatan Progress',
                  subtitle: 'Catat perkembangan penelitian',
                  color: Colors.teal,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => CatatanPenelitianScreen(
                          penelitian: _penelitian!,
                        ),
                      ),
                    );
                  },
                ),
                
                const SizedBox(height: 12),
                
                // Dokumen Card
                _buildActionCard(
                  icon: Icons.file_copy_rounded,
                  title: 'Dokumen',
                  subtitle: 'Kelola dokumen penelitian',
                  color: Colors.amber.shade800,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => DokumenPenelitianScreen(
                          penelitian: _penelitian!,
                        ),
                      ),
                    );
                  },
                ),
                
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ],
    );
  }
  
  Widget _buildActionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 2,
      shadowColor: Colors.black12,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios, size: 16),
            ],
          ),
        ),
      ),
    );
  }

  Color _getProgressColor(int progress) {
    if (progress < 25) return Colors.red;
    if (progress < 50) return Colors.orange;
    if (progress < 75) return Colors.blue;
    return Colors.green;
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Aktif':
        return Colors.green;
      case 'Selesai':
        return Colors.blue;
      case 'Ditunda':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }
  
  Color _getStatusTextColor(String status) {
    // Untuk status dengan background terang, gunakan teks gelap
    // Untuk status dengan background gelap, gunakan teks putih
    switch (status.toLowerCase()) {
      case 'selesai':
      case 'berjalan':
      case 'dibatalkan':
        return Colors.white;
      case 'tertunda':
        return Colors.black87;
      default:
        return Colors.black87;
    }
  }
}
