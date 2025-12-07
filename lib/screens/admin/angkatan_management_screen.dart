import 'package:flutter/material.dart';
import '../../helpers/database_helper.dart';
import '../../models/angkatan.dart';
import '../../models/prodi.dart';

class AngkatanManagementScreen extends StatefulWidget {
  const AngkatanManagementScreen({super.key});

  @override
  State<AngkatanManagementScreen> createState() => _AngkatanManagementScreenState();
}

class _AngkatanManagementScreenState extends State<AngkatanManagementScreen> {
  List<Angkatan> _angkatanList = [];
  List<Prodi> _prodiList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    
    final db = await DatabaseHelper.instance.database;
    
    // Load angkatan with prodi info
    final angkatanResult = await db.rawQuery('''
      SELECT a.*, p.nama as nama_prodi, p.kode as kode_prodi
      FROM angkatan a
      LEFT JOIN prodi p ON a.prodi_id = p.id
      ORDER BY a.tahun DESC, p.nama
    ''');
    
    // Load prodi list
    final prodiResult = await db.query('prodi', orderBy: 'nama');

    setState(() {
      _angkatanList = angkatanResult.map((map) => Angkatan.fromMap(map)).toList();
      _prodiList = prodiResult.map((map) => Prodi.fromMap(map)).toList();
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Angkatan'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _angkatanList.isEmpty
              ? _buildEmptyState()
              : _buildAngkatanList(),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAngkatanDialog(),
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
            Icons.groups_outlined,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'Belum ada angkatan',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAngkatanList() {
    // Group by year
    Map<int, List<Angkatan>> groupedAngkatan = {};
    for (var angkatan in _angkatanList) {
      if (!groupedAngkatan.containsKey(angkatan.tahun)) {
        groupedAngkatan[angkatan.tahun] = [];
      }
      groupedAngkatan[angkatan.tahun]!.add(angkatan);
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: groupedAngkatan.keys.length,
      itemBuilder: (context, index) {
        final tahun = groupedAngkatan.keys.elementAt(index);
        final angkatanList = groupedAngkatan[tahun]!;

        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor.withOpacity(0.1),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(12),
                    topRight: Radius.circular(12),
                  ),
                ),
                child: Text(
                  'Angkatan $tahun',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              ...angkatanList.map((angkatan) => ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.green,
                  child: Text(
                    angkatan.tahun.toString().substring(2),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                title: Text(angkatan.namaProdi ?? 'Unknown'),
                subtitle: Text('${angkatan.jumlahMahasiswa} mahasiswa'),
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
                      _showAngkatanDialog(angkatan: angkatan);
                    } else if (value == 'delete') {
                      _deleteAngkatan(angkatan);
                    }
                  },
                ),
              )),
            ],
          ),
        );
      },
    );
  }

  void _showAngkatanDialog({Angkatan? angkatan}) {
    final tahunController = TextEditingController(
      text: angkatan?.tahun.toString() ?? DateTime.now().year.toString(),
    );
    final jumlahController = TextEditingController(
      text: angkatan?.jumlahMahasiswa.toString() ?? '0',
    );
    int? selectedProdiId = angkatan?.prodiId;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(angkatan == null ? 'Tambah Angkatan' : 'Edit Angkatan'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<int>(
              value: selectedProdiId,
              decoration: const InputDecoration(
                labelText: 'Program Studi',
                border: OutlineInputBorder(),
              ),
              items: _prodiList.map((prodi) {
                return DropdownMenuItem<int>(
                  value: prodi.id,
                  child: Text('${prodi.nama} (${prodi.kode})'),
                );
              }).toList(),
              onChanged: (value) {
                selectedProdiId = value;
              },
            ),
            const SizedBox(height: 16),
            TextField(
              controller: tahunController,
              decoration: const InputDecoration(
                labelText: 'Tahun Angkatan',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: jumlahController,
              decoration: const InputDecoration(
                labelText: 'Jumlah Mahasiswa',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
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
              if (selectedProdiId != null && tahunController.text.isNotEmpty) {
                await _saveAngkatan(
                  angkatan?.id,
                  selectedProdiId!,
                  int.parse(tahunController.text),
                  int.parse(jumlahController.text),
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

  Future<void> _saveAngkatan(int? id, int prodiId, int tahun, int jumlah) async {
    final db = await DatabaseHelper.instance.database;
    
    final angkatanData = Angkatan(
      id: id,
      prodiId: prodiId,
      tahun: tahun,
      jumlahMahasiswa: jumlah,
    );

    try {
      if (id == null) {
        await db.insert('angkatan', angkatanData.toMap());
      } else {
        await db.update(
          'angkatan',
          angkatanData.toMap(),
          where: 'id = ?',
          whereArgs: [id],
        );
      }
      _loadData();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(id == null 
                ? 'Angkatan berhasil ditambahkan' 
                : 'Angkatan berhasil diperbarui'),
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

  Future<void> _deleteAngkatan(Angkatan angkatan) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Angkatan'),
        content: Text('Apakah Anda yakin ingin menghapus angkatan ${angkatan.tahun} ${angkatan.namaProdi}?'),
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
        await db.delete('angkatan', where: 'id = ?', whereArgs: [angkatan.id]);
        _loadData();
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Angkatan berhasil dihapus')),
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
