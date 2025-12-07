import 'package:flutter/material.dart';
import '../../helpers/database_helper.dart';
import '../../models/prodi.dart';

class ProdiManagementScreen extends StatefulWidget {
  const ProdiManagementScreen({super.key});

  @override
  State<ProdiManagementScreen> createState() => _ProdiManagementScreenState();
}

class _ProdiManagementScreenState extends State<ProdiManagementScreen> {
  List<Prodi> _prodiList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProdi();
  }

  Future<void> _loadProdi() async {
    setState(() => _isLoading = true);
    
    final db = await DatabaseHelper.instance.database;
    final result = await db.query('prodi', orderBy: 'nama');

    setState(() {
      _prodiList = result.map((map) => Prodi.fromMap(map)).toList();
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Program Studi'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _prodiList.isEmpty
              ? _buildEmptyState()
              : _buildProdiList(),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showProdiDialog(),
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
            Icons.school_outlined,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'Belum ada program studi',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProdiList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _prodiList.length,
      itemBuilder: (context, index) {
        final prodi = _prodiList[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Theme.of(context).primaryColor,
              child: Text(
                prodi.kode?.substring(0, 2).toUpperCase() ?? 
                prodi.nama.substring(0, 2).toUpperCase(),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            title: Text(
              prodi.nama,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text('${prodi.kode} • ${prodi.jenjang}'),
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
                  _showProdiDialog(prodi: prodi);
                } else if (value == 'delete') {
                  _deleteProdi(prodi);
                }
              },
            ),
          ),
        );
      },
    );
  }

  void _showProdiDialog({Prodi? prodi}) {
    final namaController = TextEditingController(text: prodi?.nama ?? '');
    final kodeController = TextEditingController(text: prodi?.kode ?? '');
    String selectedJenjang = prodi?.jenjang ?? 'S1';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(prodi == null ? 'Tambah Program Studi' : 'Edit Program Studi'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: namaController,
              decoration: const InputDecoration(
                labelText: 'Nama Program Studi',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: kodeController,
              decoration: const InputDecoration(
                labelText: 'Kode Program Studi',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: selectedJenjang,
              decoration: const InputDecoration(
                labelText: 'Jenjang',
                border: OutlineInputBorder(),
              ),
              items: ['D3', 'S1', 'S2', 'S3'].map((jenjang) {
                return DropdownMenuItem(
                  value: jenjang,
                  child: Text(jenjang),
                );
              }).toList(),
              onChanged: (value) {
                selectedJenjang = value!;
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('BATAL'),
          ),
          TextButton(
            onPressed: () async {
              if (namaController.text.isNotEmpty) {
                await _saveProdi(
                  prodi?.id,
                  namaController.text,
                  kodeController.text,
                  selectedJenjang,
                );
                if (mounted) Navigator.pop(context);
              }
            },
            child: const Text('SIMPAN'),
          ),
        ],
      ),
    );
  }

  Future<void> _saveProdi(int? id, String nama, String kode, String jenjang) async {
    final db = await DatabaseHelper.instance.database;
    
    final prodiData = Prodi(
      id: id,
      nama: nama,
      kode: kode.isEmpty ? null : kode,
      jenjang: jenjang,
    );

    try {
      if (id == null) {
        await db.insert('prodi', prodiData.toMap());
      } else {
        await db.update(
          'prodi',
          prodiData.toMap(),
          where: 'id = ?',
          whereArgs: [id],
        );
      }
      _loadProdi();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(id == null 
                ? 'Program studi berhasil ditambahkan' 
                : 'Program studi berhasil diperbarui'),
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

  Future<void> _deleteProdi(Prodi prodi) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Program Studi'),
        content: Text('Apakah Anda yakin ingin menghapus ${prodi.nama}?'),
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
        await db.delete('prodi', where: 'id = ?', whereArgs: [prodi.id]);
        _loadProdi();
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Program studi berhasil dihapus')),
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
