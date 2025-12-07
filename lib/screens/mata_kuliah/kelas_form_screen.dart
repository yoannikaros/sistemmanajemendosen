import 'package:flutter/material.dart';
import '../../helpers/database_helper.dart';
import '../../models/kelas.dart';

class KelasFormScreen extends StatefulWidget {
  final int mataKuliahId;
  final String namaMataKuliah;
  final Kelas? kelas;

  const KelasFormScreen({
    super.key,
    required this.mataKuliahId,
    required this.namaMataKuliah,
    this.kelas,
  });

  @override
  State<KelasFormScreen> createState() => _KelasFormScreenState();
}

class _KelasFormScreenState extends State<KelasFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _deskripsiController = TextEditingController();
  final _kapasitasController = TextEditingController();
  final _ruangController = TextEditingController();
  
  List<JadwalKelas> _jadwalList = [];
  bool _isLoading = false;

  // Daftar pilihan hari
  final List<String> _daftarHari = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu'
  ];

  @override
  void initState() {
    super.initState();
    _initializeForm();
  }

  void _initializeForm() async {
    // Pastikan tabel jadwal_kelas ada sebelum memuat data
    await DatabaseHelper.instance.ensureJadwalKelasTable();
    
    if (widget.kelas != null) {
      _namaController.text = widget.kelas!.nama;
      _deskripsiController.text = widget.kelas!.deskripsi ?? '';
      _kapasitasController.text = widget.kelas!.kapasitas?.toString() ?? '';
      _ruangController.text = widget.kelas!.ruang ?? '';
      
      // Load jadwal dari tabel jadwal_kelas
      await _loadJadwalKelas();
    } else {
      // Jika kelas baru, tambahkan satu jadwal kosong
      _jadwalList.add(JadwalKelas(
        hari: 'Senin',
        jamMulai: const TimeOfDay(hour: 8, minute: 0),
        jamSelesai: const TimeOfDay(hour: 10, minute: 30),
      ));
    }
  }

  Future<void> _loadJadwalKelas() async {
    if (widget.kelas?.id != null) {
      try {
        final jadwalData = await DatabaseHelper.instance.getJadwalKelas(widget.kelas!.id!);
        
        setState(() {
          _jadwalList.clear();
          
          if (jadwalData.isNotEmpty) {
            // Load jadwal dari database
            for (final jadwal in jadwalData) {
              _jadwalList.add(JadwalKelas(
                hari: jadwal['hari'] as String,
                jamMulai: _parseTimeOfDay(jadwal['jam_mulai'] as String),
                jamSelesai: _parseTimeOfDay(jadwal['jam_selesai'] as String),
              ));
            }
          } else {
            // Jika tidak ada jadwal di database, cek jadwal lama di tabel kelas
            if (widget.kelas!.hari != null && widget.kelas!.jamMulai != null && widget.kelas!.jamSelesai != null) {
              _jadwalList.add(JadwalKelas(
                hari: widget.kelas!.hari!,
                jamMulai: _parseTimeOfDay(widget.kelas!.jamMulai!),
                jamSelesai: _parseTimeOfDay(widget.kelas!.jamSelesai!),
              ));
            } else {
              // Jika tidak ada jadwal sama sekali, tambahkan jadwal default
              _jadwalList.add(JadwalKelas(
                hari: 'Senin',
                jamMulai: const TimeOfDay(hour: 8, minute: 0),
                jamSelesai: const TimeOfDay(hour: 10, minute: 30),
              ));
            }
          }
        });
      } catch (e) {
        print('Error loading jadwal kelas: $e');
        // Fallback ke jadwal default jika terjadi error
        setState(() {
          _jadwalList.clear();
          _jadwalList.add(JadwalKelas(
            hari: 'Senin',
            jamMulai: const TimeOfDay(hour: 8, minute: 0),
            jamSelesai: const TimeOfDay(hour: 10, minute: 30),
          ));
        });
      }
    }
  }

  TimeOfDay _parseTimeOfDay(String timeString) {
    try {
      final parts = timeString.split(':');
      return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
    } catch (e) {
      return const TimeOfDay(hour: 8, minute: 0);
    }
  }

  String _formatTimeOfDay(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  void _addJadwal() {
    setState(() {
      _jadwalList.add(JadwalKelas(
        hari: 'Senin',
        jamMulai: const TimeOfDay(hour: 8, minute: 0),
        jamSelesai: const TimeOfDay(hour: 10, minute: 30),
      ));
    });
  }

  void _removeJadwal(int index) {
    if (_jadwalList.length > 1) {
      setState(() {
        _jadwalList.removeAt(index);
      });
    }
  }

  Future<void> _selectTime(BuildContext context, int index, bool isStartTime) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: isStartTime ? _jadwalList[index].jamMulai : _jadwalList[index].jamSelesai,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        if (isStartTime) {
          _jadwalList[index].jamMulai = picked;
        } else {
          _jadwalList[index].jamSelesai = picked;
        }
      });
    }
  }

  Future<void> _saveKelas() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_jadwalList.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Minimal harus ada satu jadwal kelas'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Simpan data kelas tanpa jadwal (jadwal akan disimpan terpisah)
      final kelasData = {
        'mata_kuliah_id': widget.mataKuliahId,
        'nama': _namaController.text,
        'deskripsi': _deskripsiController.text.isEmpty ? null : _deskripsiController.text,
        'kapasitas': _kapasitasController.text.isEmpty ? null : int.tryParse(_kapasitasController.text),
        'hari': null, // Tidak lagi menyimpan jadwal di tabel kelas
        'jam_mulai': null,
        'jam_selesai': null,
        'ruang': _ruangController.text.isEmpty ? null : _ruangController.text,
        'foto_path': null, // Hapus foto dokumentasi sesuai permintaan
      };

      int kelasId;
      if (widget.kelas == null) {
        // Insert kelas baru
        kelasId = await DatabaseHelper.instance.insertKelas(kelasData);
      } else {
        // Update kelas yang sudah ada
        kelasId = widget.kelas!.id!;
        await DatabaseHelper.instance.updateKelas(kelasId, kelasData);
        // Hapus semua jadwal lama
        await DatabaseHelper.instance.deleteAllJadwalKelas(kelasId);
      }

      // Simpan semua jadwal ke tabel jadwal_kelas
      for (final jadwal in _jadwalList) {
        final jadwalData = {
          'kelas_id': kelasId,
          'hari': jadwal.hari,
          'jam_mulai': _formatTimeOfDay(jadwal.jamMulai),
          'jam_selesai': _formatTimeOfDay(jadwal.jamSelesai),
          'ruang': _ruangController.text.isEmpty ? null : _ruangController.text,
        };
        await DatabaseHelper.instance.insertJadwalKelas(jadwalData);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.kelas == null 
                ? 'Kelas berhasil ditambahkan' 
                : 'Kelas berhasil diperbarui'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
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
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.kelas == null ? 'Tambah Kelas' : 'Edit Kelas'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        actions: [
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            TextButton(
              onPressed: _saveKelas,
              child: const Text(
                'SIMPAN',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
        ],
      ),
      backgroundColor: Colors.grey[50],
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Info
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.school, color: Colors.blue.shade600),
                        const SizedBox(width: 8),
                        Text(
                          'Mata Kuliah',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.blue.shade600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.namaMataKuliah,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 24),
              
              // Form Fields
              _buildSectionTitle('Informasi Kelas'),
              const SizedBox(height: 16),
              
              TextFormField(
                controller: _namaController,
                decoration: const InputDecoration(
                  labelText: 'Nama Kelas *',
                  hintText: 'Contoh: Kelas A, Kelas Pagi, dll',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.class_outlined),
                  filled: true,
                  fillColor: Colors.white,
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Nama kelas tidak boleh kosong';
                  }
                  return null;
                },
              ),
              
              const SizedBox(height: 16),
              
              TextFormField(
                controller: _deskripsiController,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi',
                  hintText: 'Deskripsi singkat tentang kelas',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.description_outlined),
                  filled: true,
                  fillColor: Colors.white,
                ),
                maxLines: 3,
              ),
              
              const SizedBox(height: 16),
              
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _kapasitasController,
                      decoration: const InputDecoration(
                        labelText: 'Kapasitas',
                        hintText: 'Jumlah maksimal mahasiswa',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.people_outlined),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _ruangController,
                      decoration: const InputDecoration(
                        labelText: 'Ruangan',
                        hintText: 'Contoh: Lab Komputer 1',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.room_outlined),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 32),
              
              // Jadwal Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildSectionTitle('Jadwal Kelas'),
                  ElevatedButton.icon(
                    onPressed: _addJadwal,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Tambah Jadwal'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 16),
              
              // Jadwal List
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _jadwalList.length,
                itemBuilder: (context, index) {
                  return _buildJadwalCard(index);
                },
              ),
              
              const SizedBox(height: 32),
              
              // Save Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _saveKelas,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue.shade600,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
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
                            Text('Menyimpan...'),
                          ],
                        )
                      : Text(
                          widget.kelas == null ? 'TAMBAH KELAS' : 'PERBARUI KELAS',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: Colors.black87,
      ),
    );
  }

  Widget _buildJadwalCard(int index) {
    final jadwal = _jadwalList[index];
    
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Jadwal ${index + 1}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (_jadwalList.length > 1)
                  IconButton(
                    onPressed: () => _removeJadwal(index),
                    icon: const Icon(Icons.delete, color: Colors.red),
                    tooltip: 'Hapus jadwal',
                  ),
              ],
            ),
            
            const SizedBox(height: 16),
            
            // Dropdown Hari
            DropdownButtonFormField<String>(
              value: jadwal.hari,
              decoration: const InputDecoration(
                labelText: 'Hari',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.calendar_today),
                filled: true,
                fillColor: Colors.white,
              ),
              items: _daftarHari.map((String hari) {
                return DropdownMenuItem<String>(
                  value: hari,
                  child: Text(hari),
                );
              }).toList(),
              onChanged: (String? newValue) {
                if (newValue != null) {
                  setState(() {
                    _jadwalList[index].hari = newValue;
                  });
                }
              },
            ),
            
            const SizedBox(height: 16),
            
            // Time Pickers
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => _selectTime(context, index, true),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Jam Mulai',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.access_time),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(_formatTimeOfDay(jadwal.jamMulai)),
                          const Icon(Icons.keyboard_arrow_down),
                        ],
                      ),
                    ),
                  ),
                ),
                
                const SizedBox(width: 16),
                
                Expanded(
                  child: InkWell(
                    onTap: () => _selectTime(context, index, false),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Jam Selesai',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.access_time),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(_formatTimeOfDay(jadwal.jamSelesai)),
                          const Icon(Icons.keyboard_arrow_down),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _namaController.dispose();
    _deskripsiController.dispose();
    _kapasitasController.dispose();
    _ruangController.dispose();
    super.dispose();
  }
}

class JadwalKelas {
  String hari;
  TimeOfDay jamMulai;
  TimeOfDay jamSelesai;

  JadwalKelas({
    required this.hari,
    required this.jamMulai,
    required this.jamSelesai,
  });
}