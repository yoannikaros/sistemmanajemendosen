import 'package:flutter/material.dart';
import '../../helpers/database_helper.dart';
import '../../models/kriteria_penilaian.dart';

class KriteriaPenilaianScreen extends StatefulWidget {
  const KriteriaPenilaianScreen({super.key});

  @override
  State<KriteriaPenilaianScreen> createState() => _KriteriaPenilaianScreenState();
}

class _KriteriaPenilaianScreenState extends State<KriteriaPenilaianScreen> {
  List<KriteriaPenilaian> _kriteriaList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadKriteria();
  }

  Future<void> _loadKriteria() async {
    setState(() => _isLoading = true);
    
    try {
      final kriteriaData = await DatabaseHelper.instance.getAllKriteriaPenilaian();
      setState(() {
        _kriteriaList = kriteriaData.map((data) => KriteriaPenilaian.fromMap(data)).toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _showKriteriaDialog({KriteriaPenilaian? kriteria}) async {
    final namaController = TextEditingController(text: kriteria?.nama ?? '');
    final deskripsiController = TextEditingController(text: kriteria?.deskripsi ?? '');
    final bobotController = TextEditingController(text: kriteria?.bobot.toString() ?? '');
    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(kriteria == null ? 'Tambah Kriteria' : 'Edit Kriteria'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: namaController,
                decoration: const InputDecoration(
                  labelText: 'Nama Kriteria',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nama kriteria tidak boleh kosong';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: deskripsiController,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: bobotController,
                decoration: const InputDecoration(
                  labelText: 'Bobot (%)',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Bobot tidak boleh kosong';
                  }
                  final bobot = double.tryParse(value);
                  if (bobot == null || bobot < 0 || bobot > 100) {
                    return 'Bobot harus antara 0-100';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('BATAL'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                try {
                  final kriteriaData = {
                    'nama': namaController.text.trim(),
                    'deskripsi': deskripsiController.text.trim(),
                    'bobot': double.parse(bobotController.text),
                  };

                  if (kriteria == null) {
                    await DatabaseHelper.instance.insertKriteriaPenilaian(kriteriaData);
                  } else {
                    await DatabaseHelper.instance.updateKriteriaPenilaian(kriteria.id!, kriteriaData);
                  }

                  Navigator.pop(context);
                  _loadKriteria();
                  
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          kriteria == null 
                            ? 'Kriteria berhasil ditambahkan' 
                            : 'Kriteria berhasil diperbarui'
                        ),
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
            },
            child: Text(kriteria == null ? 'TAMBAH' : 'SIMPAN'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteKriteria(KriteriaPenilaian kriteria) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Kriteria'),
        content: Text('Apakah Anda yakin ingin menghapus kriteria "${kriteria.nama}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('BATAL'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('HAPUS'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await DatabaseHelper.instance.deleteKriteriaPenilaian(kriteria.id!);
        _loadKriteria();
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Kriteria berhasil dihapus')),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kriteria Penilaian'),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadKriteria,
              child: _kriteriaList.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.assessment_outlined,
                            size: 64,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 16),
                          Text(
                            'Belum ada kriteria penilaian',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _kriteriaList.length,
                      itemBuilder: (context, index) {
                        final kriteria = _kriteriaList[index];
                        return Card(
                          elevation: 2,
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(16),
                            title: Text(
                              kriteria.nama,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (kriteria.deskripsi.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    kriteria.deskripsi,
                                    style: TextStyle(
                                      color: Colors.grey[600],
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).primaryColor.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    'Bobot: ${kriteria.bobot}%',
                                    style: TextStyle(
                                      color: Theme.of(context).primaryColor,
                                      fontWeight: FontWeight.w500,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            trailing: PopupMenuButton(
                              itemBuilder: (context) => [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: const Row(
                                    children: [
                                      Icon(Icons.edit, size: 20),
                                      SizedBox(width: 8),
                                      Text('Edit'),
                                    ],
                                  ),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: const Row(
                                    children: [
                                      Icon(Icons.delete, size: 20, color: Colors.red),
                                      SizedBox(width: 8),
                                      Text('Hapus', style: TextStyle(color: Colors.red)),
                                    ],
                                  ),
                                ),
                              ],
                              onSelected: (value) {
                                if (value == 'edit') {
                                  _showKriteriaDialog(kriteria: kriteria);
                                } else if (value == 'delete') {
                                  _deleteKriteria(kriteria);
                                }
                              },
                            ),
                          ),
                        );
                      },
                    ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showKriteriaDialog(),
        child: const Icon(Icons.add),
      ),
    );
  }
}