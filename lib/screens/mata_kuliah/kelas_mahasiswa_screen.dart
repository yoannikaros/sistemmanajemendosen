import 'package:flutter/material.dart';
import '../../helpers/database_helper.dart';
import '../../models/mahasiswa.dart';

class KelasMahasiswaScreen extends StatefulWidget {
  final int kelasId;
  final String namaKelas;
  final int mataKuliahId;

  const KelasMahasiswaScreen({
    super.key,
    required this.kelasId,
    required this.namaKelas,
    required this.mataKuliahId,
  });

  @override
  State<KelasMahasiswaScreen> createState() => _KelasMahasiswaScreenState();
}

class _KelasMahasiswaScreenState extends State<KelasMahasiswaScreen> {
  List<Mahasiswa> _mahasiswaList = [];
  List<Mahasiswa> _availableMahasiswa = [];
  Map<int, Map<String, dynamic>> _nilaiMap = {}; // Menyimpan nilai per mahasiswa
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMahasiswa();
  }

  Future<void> _loadMahasiswa() async {
    setState(() => _isLoading = true);
    
    // Load mahasiswa in class
    final mahasiswaResult = await DatabaseHelper.instance.getMahasiswaByKelas(widget.kelasId);
    
    // Load available mahasiswa
    final availableResult = await DatabaseHelper.instance.getMahasiswaAvailableForKelas(
      widget.kelasId,
      widget.mataKuliahId,
    );
    
    // Load nilai for each mahasiswa
    final nilaiResult = await DatabaseHelper.instance.getNilaiByKelas(widget.kelasId);
    Map<int, Map<String, dynamic>> nilaiMap = {};
    
    for (var nilai in nilaiResult) {
      nilaiMap[nilai['mahasiswa_id'] as int] = nilai;
    }

    setState(() {
      _mahasiswaList = mahasiswaResult.map((map) => Mahasiswa.fromMap(map)).toList();
      _availableMahasiswa = availableResult.map((map) => Mahasiswa.fromMap(map)).toList();
      _nilaiMap = nilaiMap;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Mahasiswa - ${widget.namaKelas}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add),
            onPressed: _showAddMahasiswaDialog,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildContent(),
    );
  }

  Widget _buildContent() {
    return Column(
      children: [
        // Summary card
        Card(
          margin: const EdgeInsets.all(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Column(
                  children: [
                    Text(
                      _mahasiswaList.length.toString(),
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                    const Text('Di Kelas'),
                  ],
                ),
                Column(
                  children: [
                    Text(
                      _availableMahasiswa.length.toString(),
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.orange,
                      ),
                    ),
                    const Text('Tersedia'),
                  ],
                ),
              ],
            ),
          ),
        ),
        
        // Mahasiswa list
        Expanded(
          child: _mahasiswaList.isEmpty
              ? _buildEmptyState()
              : _buildMahasiswaList(),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.people_outline,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'Belum ada mahasiswa di kelas ini',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap tombol + untuk menambah mahasiswa',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMahasiswaList() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: _mahasiswaList.length,
      itemBuilder: (context, index) {
        final mahasiswa = _mahasiswaList[index];
        final nilai = _nilaiMap[mahasiswa.id] ?? {};
        final grade = nilai['grade'] as String? ?? 'N/A';
        
        // Tentukan warna berdasarkan grade
        Color gradeColor = _getGradeColor(grade);
        
        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 2,
          child: Column(
            children: [
              // Header mahasiswa
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.blue,
                  child: Text(
                    mahasiswa.nama.substring(0, 1).toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                title: Text(
                  mahasiswa.nama,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('NIM: ${mahasiswa.nim}', style: const TextStyle(fontSize: 12),),
                    Text('${mahasiswa.namaProdi} - Angkatan ${mahasiswa.tahunAngkatan}', style: const TextStyle(fontSize: 12),),
                  ],
                ),
                trailing: CircleAvatar(
                  backgroundColor: gradeColor,
                  child: GestureDetector(
                    onTap: () => _showOptionsDialog(mahasiswa),
                    child: Text(
                      'Edit',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ),
              
              // Nilai dan menu penilaian
              // Padding(
              //   padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              //   child: Row(
              //     children: [
              //       // UTS Button
              //       // Expanded(
              //       //   child: _buildGradeButton(
              //       //     title: 'UTS',
              //       //     nilai: nilai['uts'] as num? ?? 0,
              //       //     icon: Icons.assignment,
              //       //     color: Colors.orange,
              //       //     onTap: () => _showNilaiDialog(
              //       //       mahasiswa: mahasiswa,
              //       //       title: 'Nilai UTS',
              //       //       initialValue: (nilai['uts'] as num? ?? 0).toDouble(),
              //       //       onSave: (value) => _updateNilaiUTS(mahasiswa.id!, value),
              //       //     ),
              //       //   ),
              //       // ),
              //       // const SizedBox(width: 12),
                    
              //       // // UAS Button
              //       // Expanded(
              //       //   child: _buildGradeButton(
              //       //     title: 'UAS',
              //       //     nilai: nilai['uas'] as num? ?? 0,
              //       //     icon: Icons.school,
              //       //     color: Colors.purple,
              //       //     onTap: () => _showNilaiDialog(
              //       //       mahasiswa: mahasiswa,
              //       //       title: 'Nilai UAS',
              //       //       initialValue: (nilai['uas'] as num? ?? 0).toDouble(),
              //       //       onSave: (value) => _updateNilaiUAS(mahasiswa.id!, value),
              //       //     ),
              //       //   ),
              //       // ),
              //       const SizedBox(width: 12),
                    
              //       // Options Button
              //       Container(
              //         decoration: BoxDecoration(
              //           color: Colors.grey[200],
              //           borderRadius: BorderRadius.circular(8),
              //         ),
              //         child: IconButton(
              //           icon: const Icon(Icons.more_vert),
              //           onPressed: () => _showOptionsDialog(mahasiswa),
              //           tooltip: 'Opsi Lainnya',
              //         ),
              //       ),
              //     ],
              //   ),
              // ),
            
            ],
          ),
        );
      },
    );
  }

  void _showAddMahasiswaDialog() {
    // Controller untuk form input data mahasiswa baru
    final TextEditingController nimController = TextEditingController();
    final TextEditingController namaController = TextEditingController();
    final TextEditingController emailController = TextEditingController();
    final TextEditingController noHpController = TextEditingController();
  
    // Variabel untuk menyimpan state di dalam dialog
    int? selectedProdiId;
    int? selectedAngkatanId;
    List<Map<String, dynamic>> prodiList = [];
    List<Map<String, dynamic>> angkatanList = [];

    // Fungsi untuk load data prodi
    Future<void> loadProdi() async {
      final result = await DatabaseHelper.instance.getAllProdi();
      prodiList = result;
    }

    // Fungsi untuk load data angkatan
    Future<List<Map<String, dynamic>>> loadAngkatan() async {
      if (selectedProdiId != null) {
        final result = await DatabaseHelper.instance.getAngkatanByProdiId(selectedProdiId!);
        // Tampilkan pesan debug untuk membantu troubleshooting
        print('Data angkatan dimuat: ${result.length} items untuk prodi ID: $selectedProdiId');
        return result;
      } else {
        return [];
      }
    }

    // Menampilkan dialog
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          // Pre-load data prodi saat dialog dibuka
          if (prodiList.isEmpty) {
            // Gunakan Future.delayed agar tidak mengganggu build pertama
            Future.delayed(Duration.zero, () async {
              await loadProdi();
              if (mounted) setState(() {});
            });
          }
          
          return AlertDialog(
            title: const Text('Tambah Mahasiswa Baru'),
            content: SizedBox(
              width: double.maxFinite,
              height: 400,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nimController,
                      decoration: const InputDecoration(
                        labelText: 'NIM',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: namaController,
                      decoration: const InputDecoration(
                        labelText: 'Nama',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      decoration: const InputDecoration(
                        labelText: 'Program Studi',
                        border: OutlineInputBorder(),
                      ),
                      value: selectedProdiId,
                      hint: const Text('Pilih Prodi'),
                      items: prodiList.map((prodi) {
                        return DropdownMenuItem<int>(
                          value: prodi['id'] as int,
                          child: Text(prodi['nama'] as String),
                        );
                      }).toList(),
                      onChanged: (value) async {
                        selectedProdiId = value;
                        selectedAngkatanId = null; // Reset angkatan
                        
                        // Load angkatan berdasarkan prodi yang dipilih
                        final result = await loadAngkatan();
                        
                        if (mounted) {
                          setState(() {
                            // Update state setelah data angkatan dimuat
                            angkatanList = result;
                            print('Update state: angkatanList diperbarui dengan ${angkatanList.length} item');
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      decoration: const InputDecoration(
                        labelText: 'Angkatan',
                        border: OutlineInputBorder(),
                      ),
                      value: selectedAngkatanId,
                      hint: const Text('Pilih Angkatan'),
                      items: angkatanList.map((angkatan) {
                        return DropdownMenuItem<int>(
                          value: angkatan['id'] as int,
                          child: Text(angkatan['tahun'].toString()),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          selectedAngkatanId = value;
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: emailController,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: noHpController,
                      decoration: const InputDecoration(
                        labelText: 'No HP',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('BATAL'),
              ),
              TextButton(
                onPressed: () async {
                  // Validasi input
                  if (nimController.text.isEmpty ||
                      namaController.text.isEmpty ||
                      selectedProdiId == null ||
                      selectedAngkatanId == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('NIM, Nama, Prodi dan Angkatan harus diisi!'),
                      ),
                    );
                    return;
                  }
                  
                  try {
                    // Simpan data mahasiswa baru
                    final newMahasiswaId = await DatabaseHelper.instance.insertMahasiswa({
                      'nim': nimController.text,
                      'nama': namaController.text,
                      'prodi_id': selectedProdiId,
                      'angkatan_id': selectedAngkatanId,
                      'email': emailController.text,
                      'no_hp': noHpController.text,
                    });
                    
                    // Ambil data mahasiswa yang baru ditambahkan
                    final mahasiswaMap = await DatabaseHelper.instance.getMahasiswaById(newMahasiswaId);
                    final newMahasiswa = Mahasiswa.fromMap(mahasiswaMap);
                    
                    // Tambahkan mahasiswa ke kelas
                    await _addMahasiswaToKelas(newMahasiswa);
                    
                    Navigator.pop(context);
                    
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Mahasiswa baru berhasil ditambahkan ke kelas'),
                      ),
                    );
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Error: $e'),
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

  Future<void> _addMahasiswaToKelas(Mahasiswa mahasiswa) async {
    try {
      await DatabaseHelper.instance.addMahasiswaToKelas(widget.kelasId, mahasiswa.id!);
      _loadMahasiswa();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${mahasiswa.nama} berhasil ditambahkan ke kelas'),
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

  Future<void> _addMahasiswa(Mahasiswa mahasiswa) async {
    try {
      await DatabaseHelper.instance.addMahasiswaToKelas(widget.kelasId, mahasiswa.id!);
      _loadMahasiswa();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${mahasiswa.nama} berhasil ditambahkan'),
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

  Future<void> _removeMahasiswa(Mahasiswa mahasiswa) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Mahasiswa'),
        content: Text('Apakah Anda yakin ingin menghapus ${mahasiswa.nama} dari kelas ini?'),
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
        await DatabaseHelper.instance.removeMahasiswaFromKelas(widget.kelasId, mahasiswa.id!);
        _loadMahasiswa();
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${mahasiswa.nama} berhasil dihapus dari kelas')),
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
  
  // Helper untuk membuat tombol penilaian
  Widget _buildGradeButton({
    required String title,
    required num nilai,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(fontWeight: FontWeight.bold, color: color),
            ),
            const SizedBox(height: 2),
            Text(
              nilai.toStringAsFixed(1),
              style: TextStyle(fontSize: 16, color: color),
            ),
          ],
        ),
      ),
    );
  }
  
  // Dialog untuk input nilai
  void _showNilaiDialog({
    required Mahasiswa mahasiswa,
    required String title,
    required double initialValue,
    required Function(double) onSave,
  }) {
    final nilaiController = TextEditingController(text: initialValue.toString());
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Mahasiswa: ${mahasiswa.nama}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text('NIM: ${mahasiswa.nim}'),
            const SizedBox(height: 16),
            TextField(
              controller: nilaiController,
              decoration: const InputDecoration(
                labelText: 'Nilai (0-100)',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              autofocus: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('BATAL'),
          ),
          TextButton(
            onPressed: () {
              final nilai = double.tryParse(nilaiController.text) ?? 0;
              if (nilai >= 0 && nilai <= 100) {
                onSave(nilai);
                Navigator.pop(context);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Nilai harus antara 0-100')),
                );
              }
            },
            child: const Text('SIMPAN'),
          ),
        ],
      ),
    );
  }
  
  // Dialog opsi lainnya
  void _showOptionsDialog(Mahasiswa mahasiswa) {
    showDialog(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('Opsi untuk ${mahasiswa.nama}'),
        children: [
          ListTile(
            leading: const Icon(Icons.delete, color: Colors.red),
            title: const Text('Hapus dari Kelas'),
            onTap: () {
              Navigator.pop(context);
              _removeMahasiswa(mahasiswa);
            },
          ),
          ListTile(
            leading: const Icon(Icons.assessment, color: Colors.blue),
            title: const Text('Lihat Detail Nilai'),
            onTap: () {
              Navigator.pop(context);
              _showDetailNilaiDialog(mahasiswa);
            },
          ),
        ],
      ),
    );
  }
  
  // Dialog detail nilai
  void _showDetailNilaiDialog(Mahasiswa mahasiswa) {
    final nilai = _nilaiMap[mahasiswa.id] ?? {};
    final tugas = (nilai['tugas'] as num?)?.toDouble() ?? 0;
    final uts = (nilai['uts'] as num?)?.toDouble() ?? 0;
    final uas = (nilai['uas'] as num?)?.toDouble() ?? 0;
    final presensi = (nilai['presensi'] as num?)?.toDouble() ?? 0;
    final nilaiAkhir = (nilai['nilai_akhir'] as num?)?.toDouble() ?? 0;
    final grade = nilai['grade'] as String? ?? 'N/A';
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Detail Nilai ${mahasiswa.nama}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildDetailNilaiItem('Tugas (30%)', tugas, Colors.blue),
            _buildDetailNilaiItem('UTS (30%)', uts, Colors.orange),
            _buildDetailNilaiItem('UAS (35%)', uas, Colors.purple),
            _buildDetailNilaiItem('Presensi (5%)', presensi, Colors.green),
            const Divider(),
            _buildDetailNilaiItem('Nilai Akhir', nilaiAkhir, Colors.black),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Grade: ',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: _getGradeColor(grade),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    grade,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('TUTUP'),
          ),
        ],
      ),
    );
  }
  
  // Helper untuk item detail nilai
  Widget _buildDetailNilaiItem(String label, double nilai, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            nilai.toStringAsFixed(1),
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
  
  // Update nilai UTS
  Future<void> _updateNilaiUTS(int mahasiswaId, double nilai) async {
    try {
      await DatabaseHelper.instance.updateNilaiUTS(widget.kelasId, mahasiswaId, nilai);
      _loadMahasiswa(); // Reload data
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Nilai UTS berhasil disimpan')),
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
  
  // Update nilai UAS
  Future<void> _updateNilaiUAS(int mahasiswaId, double nilai) async {
    try {
      await DatabaseHelper.instance.updateNilaiUAS(widget.kelasId, mahasiswaId, nilai);
      _loadMahasiswa(); // Reload data
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Nilai UAS berhasil disimpan')),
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
  
  // Helper untuk mendapatkan warna berdasarkan grade
  Color _getGradeColor(String grade) {
    switch (grade) {
      case 'A':
      case 'A-':
        return Colors.green;
      case 'B+':
      case 'B':
      case 'B-':
        return Colors.blue;
      case 'C+':
      case 'C':
      case 'C-':
        return Colors.orange;
      case 'D':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}
