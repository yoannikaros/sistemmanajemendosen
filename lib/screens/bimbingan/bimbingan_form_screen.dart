import 'package:flutter/material.dart';
import '../../helpers/database_helper.dart';
import '../../models/bimbingan_skripsi.dart';
import 'dart:ui';

class BimbinganFormScreen extends StatefulWidget {
  final BimbinganSkripsi? bimbingan;

  const BimbinganFormScreen({super.key, this.bimbingan});

  @override
  State<BimbinganFormScreen> createState() => _BimbinganFormScreenState();
}

class _BimbinganFormScreenState extends State<BimbinganFormScreen> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _namaController;
  late TextEditingController _nimController;
  late TextEditingController _judulController;
  late TextEditingController _targetController;
  late TextEditingController _tanggalSeminarController;
  late TextEditingController _tanggalSidangController;
  String _status = 'Aktif';
  String _kategori = 'Bimbingan';
  int? _selectedProdiId;
  int? _selectedAngkatanId;
  List<Map<String, dynamic>> _prodiList = [];
  List<Map<String, dynamic>> _angkatanList = [];
  final List<String> _statusOptions = ['Aktif', 'Tidak Aktif', 'Selesai'];
  final List<String> _kategoriOptions = ['Bimbingan', 'Penguji'];
  bool _isLoading = false;
  
  // Untuk animasi dan efek visual
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  final _formFieldSpacing = 20.0;
  final _cornerRadius = 12.0;

  @override
  void initState() {
    super.initState();
    
    // Inisialisasi controller animasi
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
    
    _animationController.forward();
    
    _namaController = TextEditingController();
    _nimController = TextEditingController();
    _judulController = TextEditingController(text: widget.bimbingan?.judulSkripsi);
    _targetController = TextEditingController(
      text: widget.bimbingan?.targetPertemuan.toString() ?? '8'
    );
    _tanggalSeminarController = TextEditingController(text: widget.bimbingan?.tanggalSeminar);
    _tanggalSidangController = TextEditingController(text: widget.bimbingan?.tanggalSidang);
    if (widget.bimbingan != null) {
      _status = widget.bimbingan!.status;
      _kategori = widget.bimbingan!.kategori ?? 'Bimbingan';
    }
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    setState(() => _isLoading = true);
    try {
      final db = await DatabaseHelper.instance.database;
      
      // Load prodi list
      final prodiResult = await db.query('prodi', orderBy: 'nama');
      
      // Load angkatan list
      final angkatanResult = await db.query('angkatan', orderBy: 'tahun DESC');
      
      if (mounted) {
        setState(() {
          _prodiList = prodiResult;
          _angkatanList = angkatanResult;
        });
      }

      if (widget.bimbingan != null) {
        // Load mahasiswa data for editing
        final mahasiswaResult = await db.query(
          'mahasiswa',
          where: 'id = ?',
          whereArgs: [widget.bimbingan!.mahasiswaId],
        );
        
        if (mahasiswaResult.isNotEmpty && mounted) {
          final mahasiswa = mahasiswaResult.first;
          _namaController.text = mahasiswa['nama'] as String;
          _nimController.text = mahasiswa['nim'] as String;
          _selectedProdiId = mahasiswa['prodi_id'] as int;
          _selectedAngkatanId = mahasiswa['angkatan_id'] as int;
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(child: Text('Error memuat data: $e')),
              ],
            ),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            margin: const EdgeInsets.all(10),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _namaController.dispose();
    _nimController.dispose();
    _judulController.dispose();
    _targetController.dispose();
    _tanggalSeminarController.dispose();
    _tanggalSidangController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _showDeleteConfirmation() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_cornerRadius),
          ),
          title: Row(
            children: [
              Icon(Icons.warning, color: Colors.red.shade600),
              const SizedBox(width: 12),
              const Text('Konfirmasi Hapus'),
            ],
          ),
          content: Text(
            'Apakah Anda yakin ingin menghapus bimbingan "${_judulController.text}" untuk mahasiswa ${_namaController.text}?\n\nTindakan ini tidak dapat dibatalkan dan akan menghapus semua data terkait.',
            style: const TextStyle(fontSize: 16),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade600,
                foregroundColor: Colors.white,
              ),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (result == true) {
      await _deleteBimbingan();
    }
  }

  Future<void> _deleteBimbingan() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final db = await DatabaseHelper.instance.database;
      
      // Hapus bimbingan skripsi
      await db.delete(
        'bimbingan_skripsi',
        where: 'id = ?',
        whereArgs: [widget.bimbingan!.id],
      );

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        
        // Tampilkan snackbar sukses
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_outline, color: Colors.white),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Bimbingan berhasil dihapus',
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.green.shade700,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            margin: const EdgeInsets.all(10),
            duration: const Duration(seconds: 3),
          ),
        );
        
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        
        // Tampilkan error
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(child: Text('Error menghapus bimbingan: $e')),
              ],
            ),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            margin: const EdgeInsets.all(10),
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  Future<void> _saveBimbingan() async {
    if (!_formKey.currentState!.validate()) {
      // Animasi shake pada form jika validasi gagal
      _animationController.reset();
      _animationController.forward();
      return;
    }
    
    if (_selectedProdiId == null || _selectedAngkatanId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: Colors.white),
              const SizedBox(width: 12),
              const Expanded(child: Text('Pilih Prodi dan Angkatan')),
            ],
          ),
          backgroundColor: Colors.orange.shade800,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          margin: const EdgeInsets.all(10),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    final db = await DatabaseHelper.instance.database;

    try {
      int mahasiswaId;
      
      if (widget.bimbingan == null) {
        // Insert new mahasiswa
        final mahasiswaMap = {
          'nama': _namaController.text,
          'nim': _nimController.text,
          'prodi_id': _selectedProdiId,
          'angkatan_id': _selectedAngkatanId,
        };
        mahasiswaId = await db.insert('mahasiswa', mahasiswaMap);
      } else {
        mahasiswaId = widget.bimbingan!.mahasiswaId;
        // Update existing mahasiswa
        await db.update(
          'mahasiswa',
          {
            'nama': _namaController.text,
            'nim': _nimController.text,
            'prodi_id': _selectedProdiId,
            'angkatan_id': _selectedAngkatanId,
          },
          where: 'id = ?',
          whereArgs: [mahasiswaId],
        );
      }

      final bimbinganData = BimbinganSkripsi(
        id: widget.bimbingan?.id,
        mahasiswaId: mahasiswaId,
        judulSkripsi: _judulController.text,
        status: _status,
        targetPertemuan: int.parse(_targetController.text),
        jumlahPertemuan: widget.bimbingan?.jumlahPertemuan ?? 0,
        progressPersen: widget.bimbingan?.progressPersen ?? 0,
        kategori: _kategori,
        tanggalSeminar: _tanggalSeminarController.text.isEmpty ? null : _tanggalSeminarController.text,
        tanggalSidang: _tanggalSidangController.text.isEmpty ? null : _tanggalSidangController.text,
      );

      if (widget.bimbingan == null) {
        await db.insert('bimbingan_skripsi', bimbinganData.toMap());
      } else {
        await db.update(
          'bimbingan_skripsi',
          bimbinganData.toMap(),
          where: 'id = ?',
          whereArgs: [widget.bimbingan!.id],
        );
      }

      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_outline, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.bimbingan == null
                        ? 'Bimbingan berhasil ditambahkan'
                        : 'Bimbingan berhasil diperbarui',
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.green.shade700,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            margin: const EdgeInsets.all(10),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(child: Text('Error: $e')),
              ],
            ),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            margin: const EdgeInsets.all(10),
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // Helper method untuk membuat input field dengan ikon dan animasi
  Widget _buildInputField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType keyboardType = TextInputType.text,
    bool isRequired = false,
    int maxLines = 1,
  }) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Container(
        margin: EdgeInsets.only(bottom: _formFieldSpacing),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(_cornerRadius),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          decoration: InputDecoration(
            labelText: label,
            hintText: isRequired ? '$label *' : label,
            prefixIcon: Icon(icon, color: Theme.of(context).primaryColor),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(_cornerRadius),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(_cornerRadius),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(_cornerRadius),
              borderSide: BorderSide(color: Theme.of(context).primaryColor, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(_cornerRadius),
              borderSide: const BorderSide(color: Colors.red, width: 1),
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
          validator: validator,
        ),
      ),
    );
  }
  
  // Helper method untuk memilih tanggal
  Future<void> _selectDate(BuildContext context, TextEditingController controller) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: Theme.of(context).primaryColor,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      controller.text = "${picked.day.toString().padLeft(2, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.year}";
    }
  }

  // Helper method untuk membuat date field dengan ikon dan animasi
  Widget _buildDateField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
  }) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Container(
        margin: EdgeInsets.only(bottom: _formFieldSpacing),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(_cornerRadius),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: TextFormField(
          controller: controller,
          readOnly: true,
          onTap: () => _selectDate(context, controller),
          decoration: InputDecoration(
            labelText: label,
            hintText: 'Pilih $label',
            prefixIcon: Icon(icon, color: Theme.of(context).primaryColor),
            suffixIcon: Icon(Icons.calendar_today, color: Theme.of(context).primaryColor),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(_cornerRadius),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(_cornerRadius),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(_cornerRadius),
              borderSide: BorderSide(color: Theme.of(context).primaryColor, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(_cornerRadius),
              borderSide: const BorderSide(color: Colors.red, width: 1),
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
          validator: validator,
        ),
      ),
    );
  }

  // Helper method untuk membuat dropdown field dengan ikon dan animasi
  Widget _buildDropdownField<T>({
    required String label,
    required IconData icon,
    required T? value,
    required List<DropdownMenuItem<T>> items,
    required Function(T?) onChanged,
    String? Function(T?)? validator,
  }) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Container(
        margin: EdgeInsets.only(bottom: _formFieldSpacing),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(_cornerRadius),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: DropdownButtonFormField<T>(
          value: value,
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: Icon(icon, color: Theme.of(context).primaryColor),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(_cornerRadius),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(_cornerRadius),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(_cornerRadius),
              borderSide: BorderSide(color: Theme.of(context).primaryColor, width: 2),
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
          items: items,
          onChanged: onChanged,
          validator: validator,
          icon: Icon(Icons.arrow_drop_down, color: Theme.of(context).primaryColor),
          isExpanded: true,
          dropdownColor: Colors.white,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Theme.of(context).primaryColor,
        title: Text(
          widget.bimbingan == null ? 'Tambah Bimbingan' : 'Edit Bimbingan',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          if (widget.bimbingan != null) // Tampilkan tombol hapus hanya saat edit
            IconButton(
              onPressed: _isLoading ? null : _showDeleteConfirmation,
              icon: const Icon(Icons.delete, color: Colors.white),
              tooltip: 'Hapus Bimbingan',
            ),
          TextButton.icon(
            onPressed: _isLoading ? null : _saveBimbingan,
            icon: _isLoading 
              ? Container(
                  width: 24,
                  height: 24,
                  padding: const EdgeInsets.all(2.0),
                  child: const CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 3,
                  ),
                )
              : const Icon(Icons.save, color: Colors.white),
            label: Text(
              'SIMPAN',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
            style: TextButton.styleFrom(
              backgroundColor: _isLoading 
                ? Theme.of(context).primaryColor.withOpacity(0.7)
                : Theme.of(context).primaryColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _isLoading && _prodiList.isEmpty ? 
        Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(
                'Memuat data...',
                style: TextStyle(color: Colors.grey.shade700),
              ),
            ],
          ),
        ) : 
        Stack(
          children: [
            // Header gradient
            Container(
              height: 100,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Theme.of(context).primaryColor,
                    Theme.of(context).primaryColor.withOpacity(0.0),
                  ],
                ),
              ),
            ),
            
            // Form content
            Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 100),
                children: [
                  // Header card
                  FadeTransition(
                    opacity: _fadeAnimation,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 24),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Theme.of(context).primaryColor,
                            Theme.of(context).primaryColor.withOpacity(0.8),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(_cornerRadius),
                        boxShadow: [
                          BoxShadow(
                            color: Theme.of(context).primaryColor.withOpacity(0.3),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                widget.bimbingan == null ? Icons.add_circle : Icons.edit,
                                color: Colors.white,
                                size: 28,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  widget.bimbingan == null 
                                    ? 'Tambah Bimbingan Skripsi Baru' 
                                    : 'Edit Data Bimbingan Skripsi',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Silahkan isi form berikut dengan data bimbingan skripsi yang valid',
                            style: TextStyle(color: Colors.white, fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                  ),
                  
                  // Form fields
                  _buildInputField(
                    controller: _namaController,
                    label: 'Nama Mahasiswa',
                    icon: Icons.person,
                    isRequired: true,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Nama mahasiswa tidak boleh kosong';
                      }
                      return null;
                    },
                  ),
                  
                  _buildInputField(
                    controller: _nimController,
                    label: 'NIM',
                    icon: Icons.badge,
                    isRequired: true,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'NIM tidak boleh kosong';
                      }
                      return null;
                    },
                  ),
                  
                  _buildDropdownField<int>(
                    label: 'Program Studi',
                    icon: Icons.school,
                    value: _selectedProdiId,
                    items: _prodiList.map((prodi) {
                      return DropdownMenuItem(
                        value: prodi['id'] as int,
                        child: Text(prodi['nama'] as String),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() => _selectedProdiId = value);
                    },
                    validator: (value) {
                      if (value == null) {
                        return 'Pilih program studi';
                      }
                      return null;
                    },
                  ),
                  
                  _buildDropdownField<int>(
                    label: 'Angkatan',
                    icon: Icons.people,
                    value: _selectedAngkatanId,
                    items: _angkatanList.map((angkatan) {
                      return DropdownMenuItem(
                        value: angkatan['id'] as int,
                        child: Text(angkatan['tahun'].toString()),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() => _selectedAngkatanId = value);
                    },
                    validator: (value) {
                      if (value == null) {
                        return 'Pilih angkatan';
                      }
                      return null;
                    },
                  ),
                  
                  _buildInputField(
                    controller: _judulController,
                    label: 'Judul Skripsi',
                    icon: Icons.title,
                    isRequired: true,
                    maxLines: 3,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Judul skripsi tidak boleh kosong';
                      }
                      return null;
                    },
                  ),
                  
                  _buildDropdownField<String>(
                    label: 'Kategori',
                    icon: Icons.category,
                    value: _kategori,
                    items: _kategoriOptions.map((kategori) {
                      return DropdownMenuItem(
                        value: kategori,
                        child: Text(kategori),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _kategori = value);
                      }
                    },
                  ),
                  
                  _buildDropdownField<String>(
                    label: 'Status',
                    icon: Icons.info_outline,
                    value: _status,
                    items: _statusOptions.map((status) {
                      return DropdownMenuItem(
                        value: status,
                        child: Text(status),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _status = value);
                      }
                    },
                  ),
                  
                  _buildInputField(
                    controller: _targetController,
                    label: 'Target Pertemuan',
                    icon: Icons.flag,
                    isRequired: true,
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Target pertemuan tidak boleh kosong';
                      }
                      if (int.tryParse(value) == null || int.parse(value) < 1) {
                        return 'Target pertemuan harus berupa angka positif';
                      }
                      return null;
                    },
                  ),
                  
                  _buildDateField(
                    controller: _tanggalSeminarController,
                    label: 'Tanggal Seminar',
                    icon: Icons.event,
                  ),
                  
                  _buildDateField(
                    controller: _tanggalSidangController,
                    label: 'Tanggal Sidang',
                    icon: Icons.gavel,
                  ),
                  
                  // Submit button
                  FadeTransition(
                    opacity: _fadeAnimation,
                    child: Container(
                      margin: const EdgeInsets.only(top: 16),
                      child: ElevatedButton.icon(
                        onPressed: _isLoading ? null : _saveBimbingan,
                        icon: _isLoading 
                          ? Container(
                              width: 24,
                              height: 24,
                              padding: const EdgeInsets.all(2.0),
                              child: const CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 3,
                              ),
                            )
                          : const Icon(Icons.save),
                        label: Text(_isLoading ? 'MENYIMPAN...' : 'SIMPAN BIMBINGAN'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Theme.of(context).primaryColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(_cornerRadius),
                          ),
                          elevation: 2,
                        ),
                      ),
                    ),
                  ),
                  ],
                ),
              ),
            ],
    ));
  }
}
