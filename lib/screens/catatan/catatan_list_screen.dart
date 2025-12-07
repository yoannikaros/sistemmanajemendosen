import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../helpers/database_helper.dart';
import 'catatan_form_screen.dart';

class CatatanListScreen extends StatefulWidget {
  const CatatanListScreen({super.key});

  @override
  State<CatatanListScreen> createState() => _CatatanListScreenState();
}

class _CatatanListScreenState extends State<CatatanListScreen> {
  List<Map<String, dynamic>> _catatanList = [];
  bool _isLoading = true;
  String _selectedFilter = 'Semua';

  final List<String> _filterOptions = ['Semua', 'Pengajaran', 'Penelitian', 'Bimbingan', 'Lainnya'];

  @override
  void initState() {
    super.initState();
    _loadCatatan();
  }

  Future<void> _loadCatatan() async {
    setState(() => _isLoading = true);
    
    final db = await DatabaseHelper.instance.database;
    String whereClause = '';
    List<dynamic> whereArgs = [];
    
    if (_selectedFilter != 'Semua') {
      whereClause = 'WHERE label = ?';
      whereArgs = [_selectedFilter];
    }
    
    final result = await db.rawQuery('''
      SELECT * FROM catatan_pribadi 
      $whereClause
      ORDER BY selesai ASC, created_at DESC
    ''', whereArgs);

    setState(() {
      _catatanList = result;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Catatan Pribadi'),
        automaticallyImplyLeading: false,
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              setState(() {
                _selectedFilter = value;
              });
              _loadCatatan();
            },
            itemBuilder: (context) => _filterOptions.map((filter) {
              return PopupMenuItem<String>(
                value: filter,
                child: Text(filter),
              );
            }).toList(),
            child: const Icon(Icons.filter_list),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _catatanList.isEmpty
              ? _buildEmptyState()
              : _buildCatatanList(),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const CatatanFormScreen(),
            ),
          );
          if (result == true) {
            _loadCatatan();
          }
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.note_outlined,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'Belum ada catatan',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap tombol + untuk menambah catatan',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCatatanList() {
    return RefreshIndicator(
      onRefresh: _loadCatatan,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _catatanList.length,
        itemBuilder: (context, index) {
          final catatan = _catatanList[index];
          final isSelesai = catatan['selesai'] == 1;
          
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: Checkbox(
                value: isSelesai,
                onChanged: (value) => _toggleSelesai(catatan['id'], value ?? false),
              ),
              title: Text(
                catatan['judul'] ?? 'Tanpa Judul',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  decoration: isSelesai ? TextDecoration.lineThrough : null,
                  color: isSelesai ? Colors.grey : null,
                ),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (catatan['isi'] != null)
                    Text(
                      catatan['isi'],
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        decoration: isSelesai ? TextDecoration.lineThrough : null,
                        color: isSelesai ? Colors.grey : null,
                      ),
                    ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      if (catatan['label'] != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: _getLabelColor(catatan['label']),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            catatan['label'],
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      if (catatan['deadline'] != null) ...[
                        const SizedBox(width: 8),
                        Icon(
                          Icons.schedule,
                          size: 16,
                          color: _isOverdue(catatan['deadline']) ? Colors.red : Colors.orange,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          DateFormat('dd/MM/yyyy').format(DateTime.parse(catatan['deadline'])),
                          style: TextStyle(
                            fontSize: 12,
                            color: _isOverdue(catatan['deadline']) ? Colors.red : Colors.orange,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
              trailing: PopupMenuButton(
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Text('Edit'),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text('Hapus'),
                  ),
                ],
                onSelected: (value) {
                  if (value == 'edit') {
                    _editCatatan(catatan);
                  } else if (value == 'delete') {
                    _deleteCatatan(catatan['id']);
                  }
                },
              ),
            ),
          );
        },
      ),
    );
  }

  Color _getLabelColor(String label) {
    switch (label) {
      case 'Pengajaran':
        return Colors.blue;
      case 'Penelitian':
        return Colors.green;
      case 'Bimbingan':
        return Colors.orange;
      case 'Lainnya':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  bool _isOverdue(String deadline) {
    final deadlineDate = DateTime.parse(deadline);
    return deadlineDate.isBefore(DateTime.now());
  }

  Future<void> _toggleSelesai(int id, bool selesai) async {
    final db = await DatabaseHelper.instance.database;
    await db.update(
      'catatan_pribadi',
      {'selesai': selesai ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
    _loadCatatan();
  }

  Future<void> _editCatatan(Map<String, dynamic> catatan) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CatatanFormScreen(catatan: catatan),
      ),
    );
    if (result == true) {
      _loadCatatan();
    }
  }

  Future<void> _deleteCatatan(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Catatan'),
        content: const Text('Apakah Anda yakin ingin menghapus catatan ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('BATAL'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('HAPUS'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final db = await DatabaseHelper.instance.database;
      await db.delete('catatan_pribadi', where: 'id = ?', whereArgs: [id]);
      _loadCatatan();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Catatan berhasil dihapus')),
        );
      }
    }
  }
}
