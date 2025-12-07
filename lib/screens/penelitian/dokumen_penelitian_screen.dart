import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:open_file/open_file.dart';
import '../../helpers/database_helper.dart';
import '../../models/penelitian.dart';
import '../../models/dokumen_penelitian.dart';

class DokumenPenelitianScreen extends StatefulWidget {
  final Penelitian penelitian;

  const DokumenPenelitianScreen({super.key, required this.penelitian});

  @override
  State<DokumenPenelitianScreen> createState() => _DokumenPenelitianScreenState();
}

class _DokumenPenelitianScreenState extends State<DokumenPenelitianScreen> {
  List<DokumenPenelitian> _dokumenList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDokumenPenelitian();
  }

  Future<void> _loadDokumenPenelitian() async {
    setState(() => _isLoading = true);
    
    final db = await DatabaseHelper.instance.database;
    final result = await db.query(
      'dokumen_penelitian',
      where: 'penelitian_id = ?',
      whereArgs: [widget.penelitian.id],
      orderBy: 'tanggal_upload DESC',
    );

    setState(() {
      _dokumenList = result.map((map) => DokumenPenelitian.fromMap({
        'id': map['id'],
        'penelitian_id': map['penelitian_id'],
        'nama': map['nama'],
        'file_path': map['file_path'],
        'deskripsi': map['deskripsi'],
        'tanggal_upload': map['tanggal_upload'],
        'created_at': map['created_at'],
      })).toList();
      _isLoading = false;
    });
  }

  Future<void> _showDokumenForm() async {
    final formKey = GlobalKey<FormState>();
    final namaController = TextEditingController();
    final deskripsiController = TextEditingController();
    String? selectedFilePath;
    String? selectedFileName;
    DateTime selectedDate = DateTime.now();

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tambah Dokumen'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: namaController,
                  decoration: const InputDecoration(labelText: 'Nama Dokumen'),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Nama dokumen tidak boleh kosong';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: deskripsiController,
                  decoration: const InputDecoration(labelText: 'Deskripsi (opsional)'),
                  maxLines: 3,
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
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        selectedFileName ?? 'Belum ada file dipilih',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () async {
                        FilePickerResult? result = await FilePicker.platform.pickFiles();
                        if (result != null) {
                          setState(() {
                            selectedFilePath = result.files.single.path;
                            selectedFileName = result.files.single.name;
                          });
                        }
                      },
                      child: const Text('Pilih File'),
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
              if (formKey.currentState!.validate() && selectedFilePath != null) {
                // Copy file to app documents directory
                final appDocDir = await getApplicationDocumentsDirectory();
                final penelitianDir = Directory('${appDocDir.path}/penelitian/${widget.penelitian.id}/dokumen');
                if (!await penelitianDir.exists()) {
                  await penelitianDir.create(recursive: true);
                }
                
                final fileName = path.basename(selectedFilePath!);
                final savedFilePath = '${penelitianDir.path}/$fileName';
                
                await File(selectedFilePath!).copy(savedFilePath);
                
                // Save to database
                final db = await DatabaseHelper.instance.database;
                
                final dokumenData = {
                  'penelitian_id': widget.penelitian.id,
                  'nama': namaController.text,
                  'file_path': savedFilePath,
                  'deskripsi': deskripsiController.text,
                  'tanggal_upload': selectedDate.toIso8601String().split('T')[0],
                };
                
                await db.insert('dokumen_penelitian', dokumenData);
                
                if (!context.mounted) return;
                Navigator.pop(context);
                _loadDokumenPenelitian();
              } else if (selectedFilePath == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Silakan pilih file terlebih dahulu')),
                );
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteDokumen(DokumenPenelitian dokumen) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konfirmasi'),
        content: const Text('Apakah Anda yakin ingin menghapus dokumen ini?'),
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
      // Delete file
      final file = File(dokumen.filePath);
      if (await file.exists()) {
        await file.delete();
      }
      
      // Delete from database
      final db = await DatabaseHelper.instance.database;
      await db.delete(
        'dokumen_penelitian',
        where: 'id = ?',
        whereArgs: [dokumen.id],
      );
      
      _loadDokumenPenelitian();
    }
  }

  Future<void> _openFile(String filePath) async {
    final file = File(filePath);
    if (await file.exists()) {
      await OpenFile.open(filePath);
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('File tidak ditemukan')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dokumen Penelitian'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _dokumenList.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Belum ada dokumen',
                        style: TextStyle(fontSize: 16),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _showDokumenForm,
                        child: const Text('Tambah Dokumen'),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: _dokumenList.length,
                  itemBuilder: (context, index) {
                    final dokumen = _dokumenList[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: ListTile(
                        title: Text(
                          dokumen.nama,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (dokumen.tanggalUpload != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  'Tanggal: ${DateFormat('dd MMMM yyyy').format(DateTime.parse(dokumen.tanggalUpload!))}',
                                ),
                              ),
                            if (dokumen.deskripsi != null && dokumen.deskripsi!.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text('Deskripsi: ${dokumen.deskripsi}'),
                              ),
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                'File: ${path.basename(dokumen.filePath)}',
                                style: const TextStyle(color: Colors.blue),
                              ),
                            ),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.open_in_new),
                              onPressed: () => _openFile(dokumen.filePath),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete),
                              onPressed: () => _deleteDokumen(dokumen),
                            ),
                          ],
                        ),
                        isThreeLine: true,
                        onTap: () => _openFile(dokumen.filePath),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showDokumenForm,
        child: const Icon(Icons.add),
      ),
    );
  }
}