import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../helpers/database_helper.dart';
import '../../models/penelitian.dart';
import '../../models/catatan_penelitian.dart';

class CatatanPenelitianScreen extends StatefulWidget {
  final Penelitian penelitian;

  const CatatanPenelitianScreen({super.key, required this.penelitian});

  @override
  State<CatatanPenelitianScreen> createState() => _CatatanPenelitianScreenState();
}

class _CatatanPenelitianScreenState extends State<CatatanPenelitianScreen> {
  List<CatatanPenelitian> _catatanList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCatatanPenelitian();
  }
  
  Future<void> _handleDatabaseError(dynamic error) async {
    if (error.toString().contains('no such table: catatan_penelitian')) {
      final shouldReset = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: const Text('Error Database'),
          content: const Text(
            'Tabel catatan_penelitian tidak ditemukan. Ini mungkin karena database perlu diperbarui. '
            'Apakah Anda ingin mereset database untuk memperbaiki masalah ini?\n\n'
            'Catatan: Mereset database akan menghapus semua data yang ada.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Tidak'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Ya, Reset Database'),
            ),
          ],
        ),
      );
      
      if (shouldReset == true) {
        // Tampilkan loading dialog
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const AlertDialog(
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Mereset database...'),
              ],
            ),
          ),
        );
        
        try {
          // Reset database
          await DatabaseHelper.instance.resetDatabase();
          
          if (!context.mounted) return;
          Navigator.pop(context); // Tutup dialog loading
          
          // Tampilkan pesan sukses
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Database berhasil direset. Silakan restart aplikasi.')),
          );
          
          // Kembali ke halaman sebelumnya
          Future.delayed(const Duration(seconds: 2), () {
            if (context.mounted) {
              Navigator.pop(context);
            }
          });
        } catch (e) {
          if (!context.mounted) return;
          Navigator.pop(context); // Tutup dialog loading
          
          // Tampilkan pesan error
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal mereset database: ${e.toString()}')),
          );
        }
      } else {
        // Kembali ke halaman sebelumnya jika user tidak ingin reset
        if (context.mounted) {
          Navigator.pop(context);
        }
      }
    } else {
      // Tampilkan error lainnya
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${error.toString()}')),
        );
      }
    }
  }

  Future<void> _loadCatatanPenelitian() async {
    setState(() => _isLoading = true);
    
    try {
      final db = await DatabaseHelper.instance.database;
      final result = await db.query(
        'catatan_penelitian',
        where: 'penelitian_id = ?',
        whereArgs: [widget.penelitian.id],
        orderBy: 'tanggal DESC',
      );

      if (mounted) {
        setState(() {
          _catatanList = result.map((map) => CatatanPenelitian.fromMap({
            'id': map['id'],
            'penelitian_id': map['penelitian_id'],
            'catatan': map['catatan'],
            'tanggal': map['tanggal'],
            'created_at': map['created_at'],
          })).toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading catatan penelitian: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        _handleDatabaseError(e);
      }
    }
  }

  Future<void> _showCatatanForm({CatatanPenelitian? catatan}) async {
    final formKey = GlobalKey<FormState>();
    final catatanController = TextEditingController(text: catatan?.catatan ?? '');
    DateTime selectedDate = catatan?.tanggal != null ? 
        DateTime.parse(catatan!.tanggal!) : 
        DateTime.now();

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(catatan == null ? 'Tambah Catatan' : 'Edit Catatan'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: catatanController,
                  decoration: const InputDecoration(labelText: 'Catatan'),
                  maxLines: 5,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Catatan tidak boleh kosong';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Text('Tanggal:'),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextButton(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: selectedDate,
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2100),
                          );
                          if (picked != null) {
                            setState(() {
                              selectedDate = picked;
                            });
                          }
                        },
                        child: Text(
                          DateFormat('dd MMMM yyyy').format(selectedDate),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                try {
                  final db = await DatabaseHelper.instance.database;
                  
                  final catatanData = {
                    'penelitian_id': widget.penelitian.id,
                    'catatan': catatanController.text,
                    'tanggal': selectedDate.toIso8601String().split('T')[0],
                  };
                  
                  if (catatan == null) {
                    // Insert new
                    await db.insert('catatan_penelitian', catatanData);
                  } else {
                    // Update existing
                    await db.update(
                      'catatan_penelitian',
                      catatanData,
                      where: 'id = ?',
                      whereArgs: [catatan.id],
                    );
                  }
                  
                  if (!context.mounted) return;
                  Navigator.pop(context);
                  _loadCatatanPenelitian();
                } catch (e) {
                  print('Error saving catatan penelitian: $e');
                  if (!context.mounted) return;
                  Navigator.pop(context);
                  _handleDatabaseError(e);
                }
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteCatatan(CatatanPenelitian catatan) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konfirmasi'),
        content: const Text('Apakah Anda yakin ingin menghapus catatan ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    
    if (confirmed == true) {
      try {
        final db = await DatabaseHelper.instance.database;
        await db.delete(
          'catatan_penelitian',
          where: 'id = ?',
          whereArgs: [catatan.id],
        );
        
        _loadCatatanPenelitian();
      } catch (e) {
        print('Error deleting catatan penelitian: $e');
        _handleDatabaseError(e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Catatan Progress Penelitian'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _catatanList.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Belum ada catatan progress',
                        style: TextStyle(fontSize: 16),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () => _showCatatanForm(),
                        child: const Text('Tambah Catatan'),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: _catatanList.length,
                  itemBuilder: (context, index) {
                    final catatan = _catatanList[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: ListTile(
                        title: catatan.tanggal != null
                            ? Text(
                                DateFormat('dd MMMM yyyy').format(
                                  DateTime.parse(catatan.tanggal!),
                                ),
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              )
                            : const Text(
                                'Tanggal tidak tersedia',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                        subtitle: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8.0),
                          child: Text(catatan.catatan),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit),
                              onPressed: () => _showCatatanForm(catatan: catatan),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete),
                              onPressed: () => _deleteCatatan(catatan),
                            ),
                          ],
                        ),
                        isThreeLine: true,
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCatatanForm(),
        child: const Icon(Icons.add),
      ),
    );
  }
}