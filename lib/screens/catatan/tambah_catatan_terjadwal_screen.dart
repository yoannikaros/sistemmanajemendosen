import 'package:flutter/material.dart';
import '../../helpers/database_helper.dart';
import '../../models/catatan_terjadwal.dart';

class TambahCatatanTerjadwalScreen extends StatefulWidget {
  final CatatanTerjadwal? catatan;

  const TambahCatatanTerjadwalScreen({Key? key, this.catatan}) : super(key: key);

  @override
  State<TambahCatatanTerjadwalScreen> createState() => _TambahCatatanTerjadwalScreenState();
}

class _TambahCatatanTerjadwalScreenState extends State<TambahCatatanTerjadwalScreen> {
  final _formKey = GlobalKey<FormState>();
  final DatabaseHelper _databaseHelper = DatabaseHelper();
  
  final _judulController = TextEditingController();
  final _isiController = TextEditingController();
  final _kategoriController = TextEditingController();
  
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  bool _isLoading = false;
  
  final List<String> _kategoriPredefined = [
    'Belanja',
    'Jadwal Anak',
    'Acara Penting',
    'To-Do Harian',
    'Pekerjaan',
    'Kesehatan',
    'Keuangan',
    'Lainnya',
  ];
  
  String? _selectedKategori;
  bool _useCustomKategori = false;
  
  // Variabel untuk looping
  bool _isLooping = false;
  String _loopType = 'daily';
  List<int> _selectedDays = [];
  DateTime? _loopEndDate;
  
  final List<String> _loopTypes = [
    'daily',
    'weekly', 
    'monthly',
  ];
  
  final List<String> _dayNames = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.catatan != null) {
      _loadCatatanData();
    }
  }

  void _loadCatatanData() {
    final catatan = widget.catatan!;
    _judulController.text = catatan.judul;
    _isiController.text = catatan.isi;
    
    if (_kategoriPredefined.contains(catatan.kategori)) {
      _selectedKategori = catatan.kategori;
      _useCustomKategori = false;
    } else {
      _selectedKategori = 'Lainnya';
      _kategoriController.text = catatan.kategori;
      _useCustomKategori = true;
    }
    
    if (catatan.tanggal != null) {
      _selectedDate = DateTime.parse(catatan.tanggal!);
    }
    
    if (catatan.waktuPengingat != null) {
      final timeParts = catatan.waktuPengingat!.split(':');
      _selectedTime = TimeOfDay(
        hour: int.parse(timeParts[0]),
        minute: int.parse(timeParts[1]),
      );
    }
    
    // Load looping data
    _isLooping = catatan.isLooping;
    if (catatan.loopType != null) {
      _loopType = catatan.loopType!;
    }
    if (catatan.loopDays != null && catatan.loopDays!.isNotEmpty) {
      _selectedDays = catatan.loopDays!.split(',').map((e) => int.parse(e.trim())).toList();
    }
    if (catatan.loopEndDate != null) {
      _loopEndDate = DateTime.parse(catatan.loopEndDate!);
    }
  }

  @override
  void dispose() {
    _judulController.dispose();
    _isiController.dispose();
    _kategoriController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _selectTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
    );
    if (picked != null && picked != _selectedTime) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }
  
  Future<void> _selectLoopEndDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _loopEndDate ?? DateTime.now().add(const Duration(days: 30)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && picked != _loopEndDate) {
      setState(() {
        _loopEndDate = picked;
      });
    }
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  String _formatTime(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _saveCatatan() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final kategori = _useCustomKategori ? _kategoriController.text : _selectedKategori!;
      
      final catatanData = {
        'judul': _judulController.text,
        'isi': _isiController.text,
        'kategori': kategori,
        'tanggal': _selectedDate != null ? _formatDate(_selectedDate!) : null,
        'waktu_pengingat': _selectedTime != null ? _formatTime(_selectedTime!) : null,
        'is_selesai': widget.catatan?.isSelesai == true ? 1 : 0,
        'is_looping': _isLooping ? 1 : 0,
        'loop_type': _isLooping ? _loopType : null,
        'loop_days': _isLooping && _selectedDays.isNotEmpty ? _selectedDays.join(',') : null,
        'loop_end_date': _isLooping && _loopEndDate != null ? _formatDate(_loopEndDate!) : null,
        'parent_id': widget.catatan?.parentId,
      };

      if (widget.catatan != null) {
        // Update existing catatan
        await _databaseHelper.updateCatatanTerjadwal(widget.catatan!.id!, catatanData);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Catatan berhasil diperbarui')),
        );
      } else {
        // Insert new catatan
        await _databaseHelper.insertCatatanTerjadwal(catatanData);
        
        // Generate looping instances if looping is enabled
        if (_isLooping) {
          await _databaseHelper.generateLoopingCatatan();
        }
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isLooping 
                ? 'Catatan berhasil disimpan dan pengulangan telah diatur'
                : 'Catatan berhasil disimpan'),
          ),
        );
      }

      Navigator.pop(context, true);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: Text(
          widget.catatan != null ? 'Edit Catatan' : 'Tambah Catatan',
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        backgroundColor: const Color(0xFF667eea),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (_isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
              ),
            )
          else
            Container(
              margin: const EdgeInsets.only(right: 8),
              child: IconButton(
                icon: const Icon(Icons.save_rounded),
                onPressed: _saveCatatan,
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white.withOpacity(0.2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Header Section
            Container(
              padding: const EdgeInsets.all(24),
              margin: const EdgeInsets.only(bottom: 24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    const Color(0xFF667eea).withOpacity(0.1),
                    const Color(0xFF764ba2).withOpacity(0.1),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: const Color(0xFF667eea).withOpacity(0.2),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF667eea),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      widget.catatan != null ? Icons.edit_note_rounded : Icons.note_add_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.catatan != null ? 'Edit Catatan Terjadwal' : 'Buat Catatan Baru',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF2D3748),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.catatan != null 
                              ? 'Perbarui informasi catatan Anda'
                              : 'Isi form di bawah untuk membuat catatan',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            
            // Judul Section
            _buildModernCard(
              title: 'Informasi Dasar',
              icon: Icons.info_outline_rounded,
              child: Column(
                children: [
                  _buildModernTextField(
                    controller: _judulController,
                    label: 'Judul Catatan',
                    hint: 'Masukkan judul catatan',
                    icon: Icons.title_rounded,
                    isRequired: true,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Judul tidak boleh kosong';
                      }
                      return null;
                    },
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 16),
                  _buildModernTextField(
                    controller: _isiController,
                    label: 'Isi Catatan',
                    hint: 'Masukkan detail catatan',
                    icon: Icons.description_rounded,
                    isRequired: true,
                    maxLines: 4,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Isi catatan tidak boleh kosong';
                      }
                      return null;
                    },
                    textCapitalization: TextCapitalization.sentences,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            
            // Kategori
            _buildModernCard(
              title: 'Kategori',
              icon: Icons.category_rounded,
              child: Column(
                children: [
                  _buildModernDropdown(
                    value: _selectedKategori,
                    label: 'Pilih Kategori',
                    hint: 'Pilih kategori catatan',
                    icon: Icons.category_rounded,
                    isRequired: true,
                    items: _kategoriPredefined.map((kategori) {
                      return DropdownMenuItem(
                        value: kategori,
                        child: Text(kategori),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedKategori = value;
                        _useCustomKategori = value == 'Lainnya';
                        if (!_useCustomKategori) {
                          _kategoriController.clear();
                        }
                      });
                    },
                    validator: (value) {
                      if (value == null) {
                        return 'Pilih kategori';
                      }
                      return null;
                    },
                  ),
                  if (_useCustomKategori) ...[
                    const SizedBox(height: 16),
                    _buildModernTextField(
                      controller: _kategoriController,
                      label: 'Kategori Kustom',
                      hint: 'Masukkan kategori baru',
                      icon: Icons.edit_rounded,
                      isRequired: true,
                      validator: (value) {
                        if (_useCustomKategori && (value == null || value.isEmpty)) {
                          return 'Kategori kustom tidak boleh kosong';
                        }
                        return null;
                      },
                      textCapitalization: TextCapitalization.words,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            
            // Tanggal dan Waktu
            _buildModernCard(
              title: 'Jadwal & Pengingat',
              icon: Icons.schedule_rounded,
              child: Column(
                children: [
                  _buildDateTimePicker(
                    label: 'Tanggal',
                    hint: 'Pilih tanggal (opsional)',
                    icon: Icons.calendar_today_rounded,
                    value: _selectedDate != null ? _formatDate(_selectedDate!) : null,
                    onTap: _selectDate,
                    onClear: _selectedDate != null ? () {
                      setState(() {
                        _selectedDate = null;
                      });
                    } : null,
                  ),
                  const SizedBox(height: 16),
                  _buildDateTimePicker(
                    label: 'Waktu Pengingat',
                    hint: 'Pilih waktu pengingat (opsional)',
                    icon: Icons.access_time_rounded,
                    value: _selectedTime != null ? _formatTime(_selectedTime!) : null,
                    onTap: _selectTime,
                    onClear: _selectedTime != null ? () {
                      setState(() {
                        _selectedTime = null;
                      });
                    } : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            
            // Looping Options
            _buildModernCard(
              title: 'Pengulangan Catatan',
              icon: Icons.repeat_rounded,
              child: Column(
                children: [
                  // Toggle Looping
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Aktifkan Pengulangan',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey[700],
                          ),
                        ),
                      ),
                      Switch(
                        value: _isLooping,
                        onChanged: (value) {
                          setState(() {
                            _isLooping = value;
                            if (!value) {
                              _selectedDays.clear();
                              _loopEndDate = null;
                            }
                          });
                        },
                        activeColor: const Color(0xFF667eea),
                      ),
                    ],
                  ),
                  
                  if (_isLooping) ...[
                    const SizedBox(height: 16),
                    
                    // Loop Type Dropdown
                    DropdownButtonFormField<String>(
                      value: _loopType,
                      decoration: InputDecoration(
                        labelText: 'Jenis Pengulangan',
                        prefixIcon: const Icon(Icons.loop_rounded),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFF667eea)),
                        ),
                      ),
                      items: _loopTypes.map((String type) {
                        String displayText;
                        switch (type) {
                          case 'daily':
                            displayText = 'Harian';
                            break;
                          case 'weekly':
                            displayText = 'Mingguan';
                            break;
                          case 'monthly':
                            displayText = 'Bulanan';
                            break;
                          default:
                            displayText = type;
                        }
                        return DropdownMenuItem<String>(
                          value: type,
                          child: Text(displayText),
                        );
                      }).toList(),
                      onChanged: (String? newValue) {
                        setState(() {
                          _loopType = newValue!;
                          _selectedDays.clear();
                        });
                      },
                    ),
                    
                    // Weekly Days Selection
                    if (_loopType == 'weekly') ...[
                      const SizedBox(height: 16),
                      Text(
                        'Pilih Hari:',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey[700],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: List.generate(7, (index) {
                          final dayIndex = index + 1; // 1 = Monday, 7 = Sunday
                          final isSelected = _selectedDays.contains(dayIndex);
                          return FilterChip(
                            label: Text(
                              _dayNames[index],
                              style: TextStyle(
                                color: isSelected ? Colors.white : Colors.grey[700],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            selected: isSelected,
                            onSelected: (bool selected) {
                              setState(() {
                                if (selected) {
                                  _selectedDays.add(dayIndex);
                                } else {
                                  _selectedDays.remove(dayIndex);
                                }
                              });
                            },
                            backgroundColor: Colors.grey[200],
                            selectedColor: const Color(0xFF667eea),
                            checkmarkColor: Colors.white,
                          );
                        }),
                      ),
                    ],
                    
                    const SizedBox(height: 16),
                    
                    // End Date Picker
                    _buildDateTimePicker(
                      label: 'Tanggal Berakhir',
                      hint: 'Pilih tanggal berakhir pengulangan',
                      icon: Icons.event_busy_rounded,
                      value: _loopEndDate != null ? _formatDate(_loopEndDate!) : null,
                      onTap: _selectLoopEndDate,
                      onClear: _loopEndDate != null ? () {
                        setState(() {
                          _loopEndDate = null;
                        });
                      } : null,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 32),
            
            // Tombol Simpan
            Container(
              width: double.infinity,
              height: 56,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    Color(0xFF667eea),
                    Color(0xFF764ba2),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF667eea).withOpacity(0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: _isLoading ? null : _saveCatatan,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: _isLoading
                    ? const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          ),
                          SizedBox(width: 12),
                          Text(
                            'Menyimpan...',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            widget.catatan != null ? Icons.update_rounded : Icons.save_rounded,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            widget.catatan != null ? 'Perbarui Catatan' : 'Simpan Catatan',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildModernCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(
          color: Colors.grey.shade200,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF667eea).withOpacity(0.05),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF667eea),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    icon,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF2D3748),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: child,
          ),
        ],
      ),
    );
  }

  Widget _buildModernTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    bool isRequired = false,
    int maxLines = 1,
    String? Function(String?)? validator,
    TextCapitalization textCapitalization = TextCapitalization.none,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Color(0xFF2D3748),
              ),
            ),
            if (isRequired)
              const Text(
                ' *',
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.w500,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          textCapitalization: textCapitalization,
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(
              icon,
              color: const Color(0xFF667eea),
              size: 20,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF667eea), width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red, width: 2),
            ),
            filled: true,
            fillColor: Colors.grey.shade50,
            contentPadding: EdgeInsets.symmetric(
              horizontal: 16,
              vertical: maxLines > 1 ? 16 : 12,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildModernDropdown({
    required String? value,
    required String label,
    required String hint,
    required IconData icon,
    bool isRequired = false,
    required List<DropdownMenuItem<String>> items,
    required void Function(String?) onChanged,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Color(0xFF2D3748),
              ),
            ),
            if (isRequired)
              const Text(
                ' *',
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.w500,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: value,
          items: items,
          onChanged: onChanged,
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(
              icon,
              color: const Color(0xFF667eea),
              size: 20,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF667eea), width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red, width: 2),
            ),
            filled: true,
            fillColor: Colors.grey.shade50,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDateTimePicker({
    required String label,
    required String hint,
    required IconData icon,
    required String? value,
    required VoidCallback onTap,
    VoidCallback? onClear,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Color(0xFF2D3748),
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(12),
              color: Colors.grey.shade50,
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  color: const Color(0xFF667eea),
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    value ?? hint,
                    style: TextStyle(
                      color: value != null ? const Color(0xFF2D3748) : Colors.grey.shade600,
                      fontSize: 16,
                    ),
                  ),
                ),
                if (onClear != null)
                  InkWell(
                    onTap: onClear,
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        Icons.clear_rounded,
                        color: Colors.grey.shade600,
                        size: 18,
                      ),
                    ),
                  )
                else
                  Icon(
                    Icons.arrow_drop_down_rounded,
                    color: Colors.grey.shade600,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}