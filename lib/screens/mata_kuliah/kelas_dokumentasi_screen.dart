import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:intl/intl.dart';
import '../../helpers/database_helper.dart';
import '../../models/dokumentasi_kelas.dart';

class KelasDokumentasiScreen extends StatefulWidget {
  final int kelasId;
  final String namaKelas;
  final int mataKuliahId;

  const KelasDokumentasiScreen({
    super.key,
    required this.kelasId,
    required this.namaKelas,
    required this.mataKuliahId,
  });

  @override
  State<KelasDokumentasiScreen> createState() => _KelasDokumentasiScreenState();
}

class _KelasDokumentasiScreenState extends State<KelasDokumentasiScreen> {
  List<DokumentasiKelas> _dokumentasiList = [];
  List<Map<String, dynamic>> _pertemuanList = [];
  bool _isLoading = true;
  int? _selectedPertemuanId;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    
    try {
      // Load pertemuan list
      final pertemuanData = await DatabaseHelper.instance.getPertemuanByMataKuliah(widget.mataKuliahId);
      
      // Load dokumentasi list
      final dokumentasiData = await _getDokumentasiKelas();
      
      setState(() {
        _pertemuanList = pertemuanData;
        _dokumentasiList = dokumentasiData.map((map) => DokumentasiKelas.fromMap(map)).toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading data: $e')),
        );
      }
    }
  }

  Future<List<Map<String, dynamic>>> _getDokumentasiKelas() async {
    final db = await DatabaseHelper.instance.database;
    
    String query = '''
      SELECT d.*, p.pertemuan_ke, p.tanggal as tanggal_pertemuan
      FROM dokumentasi_kelas d
      LEFT JOIN pertemuan p ON d.pertemuan_id = p.id
      WHERE d.kelas_id = ?
    ''';
    
    List<dynamic> params = [widget.kelasId];
    
    if (_selectedPertemuanId != null) {
      query += ' AND d.pertemuan_id = ?';
      params.add(_selectedPertemuanId);
    }
    
    query += ' ORDER BY d.tanggal_dibuat DESC';
    
    return await db.rawQuery(query, params);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Dokumentasi - ${widget.namaKelas}'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildContent(),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddDokumentasiDialog,
        child: const Icon(Icons.add),
        tooltip: 'Tambah Dokumentasi',
      ),
    );
  }

  Widget _buildContent() {
    return Column(
      children: [
        // Filter pertemuan
        if (_pertemuanList.isNotEmpty) _buildPertemuanFilter(),
        
        // List dokumentasi
        Expanded(
          child: _dokumentasiList.isEmpty
              ? _buildEmptyState()
              : _buildDokumentasiList(),
        ),
      ],
    );
  }

  Widget _buildPertemuanFilter() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: DropdownButtonFormField<int>(
        value: _selectedPertemuanId,
        decoration: const InputDecoration(
          labelText: 'Filter Pertemuan',
          border: InputBorder.none,
          prefixIcon: Icon(Icons.filter_list),
        ),
        items: [
          const DropdownMenuItem<int>(
            value: null,
            child: Text('Semua Pertemuan'),
          ),
          ..._pertemuanList.map((pertemuan) {
            return DropdownMenuItem<int>(
              value: pertemuan['id'] as int,
              child: Text(
                'Pertemuan ${pertemuan['pertemuan_ke']} - ${DateFormat('dd/MM/yyyy').format(DateTime.parse(pertemuan['tanggal']))}',
              ),
            );
          }),
        ],
        onChanged: (value) {
          setState(() {
            _selectedPertemuanId = value;
          });
          _loadData();
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.photo_library_outlined,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'Belum ada dokumentasi',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap tombol + untuk menambah dokumentasi',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDokumentasiList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _dokumentasiList.length,
      itemBuilder: (context, index) {
        final dokumentasi = _dokumentasiList[index];
        final pertemuan = _pertemuanList.firstWhere(
          (p) => p['id'] == dokumentasi.pertemuanId,
          orElse: () => {'pertemuan_ke': 0, 'tanggal': DateTime.now().toIso8601String()},
        );
        
        return Card(
          elevation: 3,
          margin: const EdgeInsets.only(bottom: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor.withOpacity(0.1),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(12),
                    topRight: Radius.circular(12),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.description,
                      color: Theme.of(context).primaryColor,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            dokumentasi.judul,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            'Pertemuan ${pertemuan['pertemuan_ke']} - ${DateFormat('dd/MM/yyyy').format(DateTime.parse(pertemuan['tanggal']))}',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuButton(
                      onSelected: (value) {
                        if (value == 'edit') {
                          _showEditDokumentasiDialog(dokumentasi);
                        } else if (value == 'delete') {
                          _deleteDokumentasi(dokumentasi);
                        }
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit, color: Colors.blue),
                              SizedBox(width: 8),
                              Text('Edit'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete, color: Colors.red),
                              SizedBox(width: 8),
                              Text('Hapus'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              
              // Content
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (dokumentasi.deskripsi != null && dokumentasi.deskripsi!.isNotEmpty) ...[
                      Text(
                        dokumentasi.deskripsi!,
                        style: const TextStyle(fontSize: 14),
                      ),
                      const SizedBox(height: 12),
                    ],
                    
                    // Foto
                    if (dokumentasi.fotoPath != null && dokumentasi.fotoPath!.isNotEmpty)
                      GestureDetector(
                        onTap: () => _showImageDialog(dokumentasi.fotoPath!),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.file(
                            File(dokumentasi.fotoPath!),
                            height: 200,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                height: 200,
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: Colors.grey[200],
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.broken_image, size: 48, color: Colors.grey),
                                    SizedBox(height: 8),
                                    Text('Foto tidak dapat dimuat'),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    
                    const SizedBox(height: 8),
                    Text(
                      'Dibuat: ${DateFormat('dd/MM/yyyy HH:mm').format(dokumentasi.tanggalDibuat)}',
                      style: TextStyle(
                        color: Colors.grey[500],
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showAddDokumentasiDialog() {
    _showDokumentasiDialog();
  }

  void _showEditDokumentasiDialog(DokumentasiKelas dokumentasi) {
    _showDokumentasiDialog(dokumentasi: dokumentasi);
  }

  void _showDokumentasiDialog({DokumentasiKelas? dokumentasi}) {
    final judulController = TextEditingController(text: dokumentasi?.judul ?? '');
    final deskripsiController = TextEditingController(text: dokumentasi?.deskripsi ?? '');
    int? selectedPertemuanId = dokumentasi?.pertemuanId;
    File? selectedImage;
    String? existingImagePath = dokumentasi?.fotoPath;
    
    if (existingImagePath != null && existingImagePath.isNotEmpty) {
      selectedImage = File(existingImagePath);
    }

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text(dokumentasi == null ? 'Tambah Dokumentasi' : 'Edit Dokumentasi'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Pilih Pertemuan
                  DropdownButtonFormField<int>(
                    value: selectedPertemuanId,
                    decoration: const InputDecoration(
                      labelText: 'Pilih Pertemuan',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.calendar_today),
                    ),
                    items: _pertemuanList.map((pertemuan) {
                      return DropdownMenuItem<int>(
                        value: pertemuan['id'] as int,
                        child: Text(
                          'Pertemuan ${pertemuan['pertemuan_ke']} - ${DateFormat('dd/MM/yyyy').format(DateTime.parse(pertemuan['tanggal']))}',
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setDialogState(() {
                        selectedPertemuanId = value;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  
                  // Judul
                  TextField(
                    controller: judulController,
                    decoration: const InputDecoration(
                      labelText: 'Judul Dokumentasi',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.title),
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Deskripsi
                  TextField(
                    controller: deskripsiController,
                    decoration: const InputDecoration(
                      labelText: 'Deskripsi (Opsional)',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.description),
                    ),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 16),
                  
                  // Foto
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      children: [
                        if (selectedImage != null) ...[
                          ClipRRect(
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                            child: Image.file(
                              selectedImage!,
                              height: 150,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                TextButton.icon(
                                  onPressed: () async {
                                    final image = await _pickImage();
                                    if (image != null) {
                                      setDialogState(() {
                                        selectedImage = image;
                                      });
                                    }
                                  },
                                  icon: const Icon(Icons.edit),
                                  label: const Text('Ganti Foto'),
                                ),
                                TextButton.icon(
                                  onPressed: () {
                                    setDialogState(() {
                                      selectedImage = null;
                                    });
                                  },
                                  icon: const Icon(Icons.delete, color: Colors.red),
                                  label: const Text('Hapus', style: TextStyle(color: Colors.red)),
                                ),
                              ],
                            ),
                          ),
                        ] else ...[
                          Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.photo_camera,
                                  size: 48,
                                  color: Colors.grey,
                                ),
                                const SizedBox(height: 8),
                                const Text('Tambah Foto (Opsional)'),
                                const SizedBox(height: 12),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                  children: [
                                    ElevatedButton.icon(
                                      onPressed: () async {
                                        final image = await _pickImage(source: ImageSource.camera);
                                        if (image != null) {
                                          setDialogState(() {
                                            selectedImage = image;
                                          });
                                        }
                                      },
                                      icon: const Icon(Icons.camera_alt),
                                      label: const Text('Kamera'),
                                    ),
                                    ElevatedButton.icon(
                                      onPressed: () async {
                                        final image = await _pickImage(source: ImageSource.gallery);
                                        if (image != null) {
                                          setDialogState(() {
                                            selectedImage = image;
                                          });
                                        }
                                      },
                                      icon: const Icon(Icons.photo_library),
                                      label: const Text('Galeri'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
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
                  if (judulController.text.isNotEmpty && selectedPertemuanId != null) {
                    await _saveDokumentasi(
                      dokumentasi: dokumentasi,
                      judul: judulController.text,
                      deskripsi: deskripsiController.text,
                      pertemuanId: selectedPertemuanId!,
                      imageFile: selectedImage,
                      existingImagePath: existingImagePath,
                    );
                    if (context.mounted) Navigator.pop(context);
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Judul dan pertemuan harus diisi'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                },
                child: const Text('SIMPAN'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<File?> _pickImage({ImageSource source = ImageSource.gallery}) async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: source,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        return File(pickedFile.path);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memilih gambar: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
    return null;
  }

  Future<String?> _saveImageToAppDirectory(File imageFile) async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final dokumentasiDir = Directory(path.join(appDir.path, 'dokumentasi_kelas'));
      
      if (!await dokumentasiDir.exists()) {
        await dokumentasiDir.create(recursive: true);
      }
      
      final fileName = 'dokumentasi_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final savedImage = await imageFile.copy(path.join(dokumentasiDir.path, fileName));
      
      return savedImage.path;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan gambar: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return null;
    }
  }

  Future<void> _saveDokumentasi({
    DokumentasiKelas? dokumentasi,
    required String judul,
    required String deskripsi,
    required int pertemuanId,
    File? imageFile,
    String? existingImagePath,
  }) async {
    try {
      String? fotoPath;
      
      if (imageFile != null) {
        // Jika ada gambar baru yang dipilih
        if (existingImagePath == null || imageFile.path != existingImagePath) {
          fotoPath = await _saveImageToAppDirectory(imageFile);
        } else {
          // Jika gambar tidak berubah
          fotoPath = existingImagePath;
        }
      }
      
      final db = await DatabaseHelper.instance.database;
      
      if (dokumentasi == null) {
        // Insert new dokumentasi
        await db.insert('dokumentasi_kelas', {
          'kelas_id': widget.kelasId,
          'pertemuan_id': pertemuanId,
          'judul': judul,
          'deskripsi': deskripsi.isEmpty ? null : deskripsi,
          'foto_path': fotoPath,
          'tanggal_dibuat': DateTime.now().toIso8601String(),
        });
      } else {
        // Update existing dokumentasi
        await db.update(
          'dokumentasi_kelas',
          {
            'pertemuan_id': pertemuanId,
            'judul': judul,
            'deskripsi': deskripsi.isEmpty ? null : deskripsi,
            'foto_path': fotoPath,
            'tanggal_diperbarui': DateTime.now().toIso8601String(),
          },
          where: 'id = ?',
          whereArgs: [dokumentasi.id],
        );
      }
      
      _loadData();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(dokumentasi == null ? 'Dokumentasi berhasil ditambahkan' : 'Dokumentasi berhasil diperbarui'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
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

  Future<void> _deleteDokumentasi(DokumentasiKelas dokumentasi) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Dokumentasi'),
        content: Text('Apakah Anda yakin ingin menghapus dokumentasi "${dokumentasi.judul}"?'),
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
      try {
        final db = await DatabaseHelper.instance.database;
        await db.delete(
          'dokumentasi_kelas',
          where: 'id = ?',
          whereArgs: [dokumentasi.id],
        );
        
        // Hapus file foto jika ada
        if (dokumentasi.fotoPath != null && dokumentasi.fotoPath!.isNotEmpty) {
          try {
            final file = File(dokumentasi.fotoPath!);
            if (await file.exists()) {
              await file.delete();
            }
          } catch (e) {
            // Ignore file deletion errors
          }
        }
        
        _loadData();
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Dokumentasi berhasil dihapus'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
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
  }

  void _showImageDialog(String imagePath) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                child: Image.file(
                  File(imagePath),
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.broken_image, size: 64, color: Colors.white),
                          SizedBox(height: 16),
                          Text(
                            'Foto tidak dapat dimuat',
                            style: TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
            Positioned(
              top: 16,
              right: 16,
              child: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close, color: Colors.white, size: 32),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.black54,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}