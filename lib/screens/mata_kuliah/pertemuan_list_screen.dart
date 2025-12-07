import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../helpers/database_helper.dart';
import '../../models/pertemuan.dart';

class PertemuanListScreen extends StatefulWidget {
  final int mataKuliahId;
  final String namaMataKuliah;

  const PertemuanListScreen({
    super.key,
    required this.mataKuliahId,
    required this.namaMataKuliah,
  });

  @override
  State<PertemuanListScreen> createState() => _PertemuanListScreenState();
}

class _PertemuanListScreenState extends State<PertemuanListScreen> {
  List<Pertemuan> _pertemuanList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPertemuan();
  }

  Future<void> _loadPertemuan() async {
    setState(() => _isLoading = true);
    
    final db = await DatabaseHelper.instance.database;
    final result = await db.query(
      'pertemuan',
      where: 'mata_kuliah_id = ?',
      whereArgs: [widget.mataKuliahId],
      orderBy: 'pertemuan_ke',
    );

    setState(() {
      _pertemuanList = result.map((map) => Pertemuan.fromMap(map)).toList();
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Pertemuan - ${widget.namaMataKuliah}'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _pertemuanList.isEmpty
              ? _buildEmptyState()
              : _buildPertemuanList(),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showPertemuanDialog(),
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
            Icons.calendar_today_outlined,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'Belum ada pertemuan',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap tombol + untuk menambah pertemuan',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPertemuanList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _pertemuanList.length,
      itemBuilder: (context, index) {
        final pertemuan = _pertemuanList[index];

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Theme.of(context).primaryColor,
              child: Text(
                pertemuan.pertemuanKe.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            title: Text(
              'Pertemuan ${pertemuan.pertemuanKe}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DateFormat('dd MMMM yyyy', 'id_ID').format(
                    DateTime.parse(pertemuan.tanggal),
                  ),
                ),
                if (pertemuan.materi != null)
                  Text(
                    pertemuan.materi!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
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
                  _showPertemuanDialog(pertemuan: pertemuan);
                } else if (value == 'delete') {
                  _deletePertemuan(pertemuan);
                }
              },
            ),
            onTap: () => _showPertemuanDetail(pertemuan),
          ),
        );
      },
    );
  }

  void _showPertemuanDialog({Pertemuan? pertemuan}) {
    final pertemuanKeController = TextEditingController(
      text: pertemuan?.pertemuanKe.toString() ?? (_pertemuanList.length + 1).toString(),
    );
    final materiController = TextEditingController(text: pertemuan?.materi ?? '');
    
    DateTime selectedDate = pertemuan != null 
        ? DateTime.parse(pertemuan.tanggal)
        : DateTime.now();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(pertemuan == null ? 'Tambah Pertemuan' : 'Edit Pertemuan'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: pertemuanKeController,
                  decoration: const InputDecoration(
                    labelText: 'Pertemuan Ke',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (date != null) {
                      setState(() {
                        selectedDate = date;
                      });
                    }
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Tanggal',
                      border: OutlineInputBorder(),
                      suffixIcon: Icon(Icons.calendar_today),
                    ),
                    child: Text(
                      DateFormat('dd MMMM yyyy', 'id_ID').format(selectedDate),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: materiController,
                  decoration: const InputDecoration(
                    labelText: 'Materi',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('BATAL'),
            ),
            TextButton(
              onPressed: () async {
                if (pertemuanKeController.text.isNotEmpty) {
                  await _savePertemuan(
                    pertemuan?.id,
                    int.parse(pertemuanKeController.text),
                    selectedDate,
                    materiController.text,
                  );
                  if (mounted) Navigator.pop(context);
                }
              },
              child: const Text('SIMPAN'),
            ),
          ],
        ),
      ),
    );
  }

  void _showPertemuanDetail(Pertemuan pertemuan) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Pertemuan ${pertemuan.pertemuanKe}'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetailRow('Tanggal', 
                DateFormat('dd MMMM yyyy', 'id_ID').format(DateTime.parse(pertemuan.tanggal))),
              if (pertemuan.materi != null)
                _buildDetailRow('Materi', pertemuan.materi!),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('TUTUP'),
        ),
      ],
    ),
  );
}

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          Text(value),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Future<void> _savePertemuan(
    int? id,
    int pertemuanKe,
    DateTime tanggal,
    String materi,
  ) async {
    final db = await DatabaseHelper.instance.database;
    
    final pertemuanData = Pertemuan(
      id: id,
      mataKuliahId: widget.mataKuliahId,
      pertemuanKe: pertemuanKe,
      tanggal: tanggal.toIso8601String(),
      materi: materi.isEmpty ? null : materi,
    );

    try {
      if (id == null) {
        await db.insert('pertemuan', pertemuanData.toMap());
      } else {
        await db.update(
          'pertemuan',
          pertemuanData.toMap(),
          where: 'id = ?',
          whereArgs: [id],
        );
      }
      
      _loadPertemuan();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(id == null 
                ? 'Pertemuan berhasil ditambahkan' 
                : 'Pertemuan berhasil diperbarui'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _deletePertemuan(Pertemuan pertemuan) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Pertemuan'),
        content: Text('Apakah Anda yakin ingin menghapus Pertemuan ${pertemuan.pertemuanKe}?'),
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
      
      try {
        await db.delete('pertemuan', where: 'id = ?', whereArgs: [pertemuan.id]);
        _loadPertemuan();
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Pertemuan berhasil dihapus')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e')),
          );
        }
      }
    }
  }
}
