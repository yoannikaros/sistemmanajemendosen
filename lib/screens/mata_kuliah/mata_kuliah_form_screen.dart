import 'package:flutter/material.dart';
import '../../helpers/database_helper.dart';
import '../../models/mata_kuliah.dart';
import 'dart:ui';

class MataKuliahFormScreen extends StatefulWidget {
  final MataKuliah? mataKuliah;

  const MataKuliahFormScreen({super.key, this.mataKuliah});

  @override
  State<MataKuliahFormScreen> createState() => _MataKuliahFormScreenState();
}

class _MataKuliahFormScreenState extends State<MataKuliahFormScreen> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _kodeController = TextEditingController();
  final _sksController = TextEditingController();

  int? _selectedProdiId;
  int? _selectedAngkatanId;
  int? _selectedSemesterId;

  List<Map<String, dynamic>> _prodiList = [];
  List<Map<String, dynamic>> _angkatanList = [];
  List<Map<String, dynamic>> _semesterList = [];
  
  // Untuk animasi dan efek visual
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  bool _isLoading = false;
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
    
    _loadDropdownData();
    if (widget.mataKuliah != null) {
      _fillForm();
    }
  }

  void _fillForm() {
    final mk = widget.mataKuliah!;
    _namaController.text = mk.nama;
    _kodeController.text = mk.kode ?? '';
    _sksController.text = mk.sks?.toString() ?? '';
    _selectedProdiId = mk.prodiId;
    _selectedAngkatanId = mk.angkatanId;
    _selectedSemesterId = mk.semesterId;
  }

  Future<void> _loadDropdownData() async {
    setState(() {
      _isLoading = true;
    });
    
    try {
      final db = await DatabaseHelper.instance.database;
      
      final prodi = await db.query('prodi');
      final angkatan = await db.query('angkatan');
      final semester = await db.query('semester', where: 'is_active = 1');

      if (mounted) {
        setState(() {
          _prodiList = prodi;
          _angkatanList = angkatan;
          _semesterList = semester;
          
          if (_semesterList.isNotEmpty && _selectedSemesterId == null) {
            _selectedSemesterId = _semesterList.first['id'];
          }
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error memuat data: $e')),
        );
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
  
  // Helper method untuk membuat dropdown field dengan ikon dan animasi
  Widget _buildDropdownField<T>({
    required String label,
    required IconData icon,
    required T? value,
    required List<DropdownMenuItem<T>> items,
    required Function(T?) onChanged,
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
          widget.mataKuliah == null ? 'Tambah Mata Kuliah' : 'Edit Mata Kuliah',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          if (widget.mataKuliah != null) // Tampilkan tombol hapus hanya saat edit
            IconButton(
              onPressed: _isLoading ? null : _showDeleteConfirmation,
              icon: const Icon(Icons.delete, color: Colors.white),
              tooltip: 'Hapus Mata Kuliah',
            ),
          TextButton.icon(
            onPressed: _isLoading ? null : _saveMataKuliah,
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
                                widget.mataKuliah == null ? Icons.add_circle : Icons.edit,
                                color: Colors.white,
                                size: 28,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  widget.mataKuliah == null 
                                    ? 'Tambah Mata Kuliah Baru' 
                                    : 'Edit Data Mata Kuliah',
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
                            'Silahkan isi form berikut dengan data mata kuliah yang valid',
                            style: TextStyle(color: Colors.white, fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                  ),
                  
                  // Form fields
                  _buildInputField(
                    controller: _namaController,
                    label: 'Nama Mata Kuliah',
                    icon: Icons.book,
                    isRequired: true,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Nama mata kuliah harus diisi';
                      }
                      return null;
                    },
                  ),
                  
                  _buildInputField(
                    controller: _kodeController,
                    label: 'Kode Mata Kuliah',
                    icon: Icons.code,
                  ),
                  
                  _buildInputField(
                    controller: _sksController,
                    label: 'SKS',
                    icon: Icons.timer,
                    keyboardType: TextInputType.number,
                  ),
                  
                  _buildDropdownField<int>(
                    label: 'Semester',
                    icon: Icons.calendar_today,
                    value: _selectedSemesterId,
                    items: _semesterList.map((semester) {
                      return DropdownMenuItem<int>(
                        value: semester['id'],
                        child: Text('${semester['nama']} ${semester['tahun_akademik']}'),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedSemesterId = value;
                      });
                    },
                  ),
                  
                  _buildDropdownField<int>(
                    label: 'Program Studi',
                    icon: Icons.school,
                    value: _selectedProdiId,
                    items: _prodiList.map((prodi) {
                      return DropdownMenuItem<int>(
                        value: prodi['id'],
                        child: Text(prodi['nama']),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedProdiId = value;
                      });
                    },
                  ),
                  
                  _buildDropdownField<int>(
                    label: 'Angkatan',
                    icon: Icons.people,
                    value: _selectedAngkatanId,
                    items: _angkatanList.map((angkatan) {
                      return DropdownMenuItem<int>(
                        value: angkatan['id'],
                        child: Text(angkatan['tahun'].toString()),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedAngkatanId = value;
                      });
                    },
                  ),
                  
                  // Submit button
                  FadeTransition(
                    opacity: _fadeAnimation,
                    child: Container(
                      margin: const EdgeInsets.only(top: 16),
                      child: ElevatedButton.icon(
                        onPressed: _isLoading ? null : _saveMataKuliah,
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
                        label: Text(_isLoading ? 'MENYIMPAN...' : 'SIMPAN MATA KULIAH'),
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
        ),
    );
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
            'Apakah Anda yakin ingin menghapus mata kuliah "${_namaController.text}"?\n\nTindakan ini tidak dapat dibatalkan dan akan menghapus semua data terkait.',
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
      await _deleteMataKuliah();
    }
  }

  Future<void> _deleteMataKuliah() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final db = await DatabaseHelper.instance.database;
      
      // Hapus mata kuliah
      await db.delete(
        'mata_kuliah',
        where: 'id = ?',
        whereArgs: [widget.mataKuliah!.id],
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
                    'Mata kuliah berhasil dihapus',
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
                Expanded(child: Text('Error menghapus mata kuliah: $e')),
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

  Future<void> _saveMataKuliah() async {
    if (!_formKey.currentState!.validate()) {
      // Animasi shake pada form jika validasi gagal
      _animationController.reset();
      _animationController.forward();
      return;
    }
    
    // Tampilkan loading indicator
    setState(() {
      _isLoading = true;
    });

    final db = await DatabaseHelper.instance.database;
    
    final data = {
      'semester_id': _selectedSemesterId,
      'prodi_id': _selectedProdiId,
      'angkatan_id': _selectedAngkatanId,
      'nama': _namaController.text.trim(),
      'kode': _kodeController.text.trim().isNotEmpty
          ? _kodeController.text.trim()
          : null,
      'sks': _sksController.text.trim().isNotEmpty
          ? int.parse(_sksController.text.trim())
          : null,
    };

    try {
      late int mataKuliahId;
      if (widget.mataKuliah == null) {
        mataKuliahId = await db.insert('mata_kuliah', data);
        
        // Generate 14 pertemuan setiap hari Senin
        await _generatePertemuanSenin(mataKuliahId);
      } else {
        await db.update(
          'mata_kuliah',
          data,
          where: 'id = ?',
          whereArgs: [widget.mataKuliah!.id],
        );
      }

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        
        // Tampilkan snackbar dengan animasi dan warna yang lebih menarik
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_outline, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.mataKuliah == null 
                      ? 'Mata kuliah berhasil ditambahkan' 
                      : 'Mata kuliah berhasil diperbarui',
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
        
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        
        // Tampilkan error dengan snackbar yang lebih informatif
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
    }
  }

  Future<void> _generatePertemuanSenin(int mataKuliahId) async {
    try {
      // Cari hari Senin pertama dari minggu ini atau minggu depan
      DateTime now = DateTime.now();
      DateTime nextMonday = _getNextMonday(now);
      
      for (int i = 0; i < 14; i++) {
        DateTime tanggalPertemuan = nextMonday.add(Duration(days: i * 7));
        
        Map<String, dynamic> pertemuanData = {
          'mata_kuliah_id': mataKuliahId,
          'pertemuan_ke': i + 1,
          'tanggal': tanggalPertemuan.toIso8601String().split('T')[0], // Format YYYY-MM-DD
          'materi': 'Pertemuan ${i + 1}',
        };
        
        await DatabaseHelper.instance.insertPertemuan(pertemuanData);
      }
    } catch (e) {
      print('Error generating pertemuan: $e');
      // Tidak perlu menampilkan error ke user karena ini adalah fitur tambahan
    }
  }

  DateTime _getNextMonday(DateTime date) {
    // Jika hari ini Senin, gunakan Senin ini
    // Jika bukan, cari Senin berikutnya
    int daysUntilMonday = (DateTime.monday - date.weekday) % 7;
    if (daysUntilMonday == 0 && date.weekday == DateTime.monday) {
      return DateTime(date.year, date.month, date.day);
    }
    return date.add(Duration(days: daysUntilMonday == 0 ? 7 : daysUntilMonday));
  }

  @override
  void dispose() {
    _namaController.dispose();
    _kodeController.dispose();
    _sksController.dispose();
    _animationController.dispose();
    super.dispose();
  }
}
