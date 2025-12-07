import 'package:flutter/material.dart';
import '../../helpers/database_helper.dart';
import '../../models/mahasiswa.dart';

class MahasiswaMataKuliahScreen extends StatefulWidget {
  final int mataKuliahId;
  final String namaMataKuliah;

  const MahasiswaMataKuliahScreen({
    super.key,
    required this.mataKuliahId,
    required this.namaMataKuliah,
  });

  @override
  State<MahasiswaMataKuliahScreen> createState() => _MahasiswaMataKuliahScreenState();
}

class _MahasiswaMataKuliahScreenState extends State<MahasiswaMataKuliahScreen> {
  List<Mahasiswa> _enrolledMahasiswa = [];
  List<Mahasiswa> _availableMahasiswa = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMahasiswa();
  }

  Future<void> _loadMahasiswa() async {
    setState(() => _isLoading = true);
    
    final db = await DatabaseHelper.instance.database;
    
    // Load enrolled mahasiswa
    final enrolledResult = await db.rawQuery('''
      SELECT m.*, p.nama as nama_prodi, a.tahun as tahun_angkatan
      FROM mahasiswa m
      JOIN mata_kuliah_mahasiswa mkm ON m.id = mkm.mahasiswa_id
      LEFT JOIN prodi p ON m.prodi_id = p.id
      LEFT JOIN angkatan a ON m.angkatan_id = a.id
      WHERE mkm.mata_kuliah_id = ?
      ORDER BY m.nama
    ''', [widget.mataKuliahId]);

    // Load available mahasiswa (not enrolled)
    final availableResult = await db.rawQuery('''
      SELECT m.*, p.nama as nama_prodi, a.tahun as tahun_angkatan
      FROM mahasiswa m
      LEFT JOIN prodi p ON m.prodi_id = p.id
      LEFT JOIN angkatan a ON m.angkatan_id = a.id
      WHERE m.id NOT IN (
        SELECT mahasiswa_id FROM mata_kuliah_mahasiswa 
        WHERE mata_kuliah_id = ?
      )
      ORDER BY m.nama
    ''', [widget.mataKuliahId]);

    setState(() {
      _enrolledMahasiswa = enrolledResult.map((map) => Mahasiswa.fromMap(map)).toList();
      _availableMahasiswa = availableResult.map((map) => Mahasiswa.fromMap(map)).toList();
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Mahasiswa - ${widget.namaMataKuliah}'),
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
                      _enrolledMahasiswa.length.toString(),
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                    const Text('Terdaftar'),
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
          child: _enrolledMahasiswa.isEmpty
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
            'Belum ada mahasiswa terdaftar',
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
      itemCount: _enrolledMahasiswa.length,
      itemBuilder: (context, index) {
        final mahasiswa = _enrolledMahasiswa[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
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
                Text('NIM: ${mahasiswa.nim}'),
                Text('${mahasiswa.namaProdi} - Angkatan ${mahasiswa.tahunAngkatan}'),
                if (mahasiswa.email != null)
                  Text('Email: ${mahasiswa.email}'),
              ],
            ),
            trailing: PopupMenuButton(
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'remove',
                  child: Text('Hapus dari Mata Kuliah'),
                ),
              ],
              onSelected: (value) {
                if (value == 'remove') {
                  _removeMahasiswa(mahasiswa);
                }
              },
            ),
          ),
        );
      },
    );
  }

  void _showAddMahasiswaDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tambah Mahasiswa'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.person_add, color: Colors.blue),
              title: const Text('Tambah Mahasiswa Baru'),
              subtitle: const Text('Buat data mahasiswa baru'),
              onTap: () {
                Navigator.pop(context);
                _showAddNewMahasiswaDialog();
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.people, color: Colors.green),
              title: const Text('Pilih dari Mahasiswa Existing'),
              subtitle: Text('${_availableMahasiswa.length} mahasiswa tersedia'),
              onTap: () {
                Navigator.pop(context);
                _showSelectExistingMahasiswaDialog();
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('BATAL'),
          ),
        ],
      ),
    );
  }

  void _showSelectExistingMahasiswaDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pilih Mahasiswa'),
        content: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: _availableMahasiswa.isEmpty
              ? const Center(child: Text('Tidak ada mahasiswa yang tersedia'))
              : ListView.builder(
                  itemCount: _availableMahasiswa.length,
                  itemBuilder: (context, index) {
                    final mahasiswa = _availableMahasiswa[index];
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.orange,
                        child: Text(
                          mahasiswa.nama.substring(0, 1).toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      title: Text(mahasiswa.nama),
                      subtitle: Text('${mahasiswa.nim} - ${mahasiswa.namaProdi}'),
                      onTap: () {
                        Navigator.pop(context);
                      },
                    );
                  },
                ),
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

  void _showAddNewMahasiswaDialog() {
    final _formKey = GlobalKey<FormState>();
    final _namaController = TextEditingController();
    final _nimController = TextEditingController();
    final _emailController = TextEditingController();
    final _noHpController = TextEditingController();
    
    int? _selectedProdiId;
    int? _selectedAngkatanId;
    List<Map<String, dynamic>> _prodiList = [];
    List<Map<String, dynamic>> _angkatanList = [];

    // Load dropdown data
    _loadDropdownData() async {
      final db = await DatabaseHelper.instance.database;
      final prodiResult = await db.query('prodi', orderBy: 'nama');
      final angkatanResult = await db.query('angkatan', orderBy: 'tahun DESC');
      
      return {
        'prodi': prodiResult,
        'angkatan': angkatanResult,
      };
    }

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Tambah Mahasiswa Baru'),
          content: FutureBuilder<Map<String, dynamic>>(
            future: _loadDropdownData(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SizedBox(
                  height: 100,
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              
              if (snapshot.hasData) {
                _prodiList = List<Map<String, dynamic>>.from(snapshot.data!['prodi']);
                _angkatanList = List<Map<String, dynamic>>.from(snapshot.data!['angkatan']);
              }

              return SingleChildScrollView(
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: _namaController,
                        decoration: const InputDecoration(
                          labelText: 'Nama Lengkap',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.person),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Nama harus diisi';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      
                      TextFormField(
                        controller: _nimController,
                        decoration: const InputDecoration(
                          labelText: 'NIM',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.badge),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'NIM harus diisi';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      
                      DropdownButtonFormField<int>(
                        value: _selectedProdiId,
                        decoration: const InputDecoration(
                          labelText: 'Program Studi',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.school),
                        ),
                        items: _prodiList.map((prodi) {
                          return DropdownMenuItem<int>(
                            value: prodi['id'] as int,
                            child: Text('${prodi['nama']} (${prodi['kode']})'),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedProdiId = value;
                          });
                        },
                        validator: (value) {
                          if (value == null) {
                            return 'Program Studi harus dipilih';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      
                      DropdownButtonFormField<int>(
                        value: _selectedAngkatanId,
                        decoration: const InputDecoration(
                          labelText: 'Angkatan',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.calendar_today),
                        ),
                        items: _angkatanList.map((angkatan) {
                          return DropdownMenuItem<int>(
                            value: angkatan['id'] as int,
                            child: Text('Angkatan ${angkatan['tahun']}'),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedAngkatanId = value;
                          });
                        },
                        validator: (value) {
                          if (value == null) {
                            return 'Angkatan harus dipilih';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      
                      TextFormField(
                        controller: _emailController,
                        decoration: const InputDecoration(
                          labelText: 'Email (Opsional)',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.email),
                        ),
                        keyboardType: TextInputType.emailAddress,
                        validator: (value) {
                          if (value != null && value.isNotEmpty) {
                            if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
                              return 'Format email tidak valid';
                            }
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      
                      TextFormField(
                        controller: _noHpController,
                        decoration: const InputDecoration(
                          labelText: 'No. HP (Opsional)',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.phone),
                        ),
                        keyboardType: TextInputType.phone,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('BATAL'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (_formKey.currentState!.validate()) {
                  await _addNewMahasiswa(
                    nama: _namaController.text,
                    nim: _nimController.text,
                    prodiId: _selectedProdiId!,
                    angkatanId: _selectedAngkatanId!,
                    email: _emailController.text.isEmpty ? null : _emailController.text,
                    noHp: _noHpController.text.isEmpty ? null : _noHpController.text,
                  );
                  Navigator.pop(context);
                }
              },
              child: const Text('SIMPAN'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addNewMahasiswa({
    required String nama,
    required String nim,
    required int prodiId,
    required int angkatanId,
    String? email,
    String? noHp,
  }) async {
    final db = await DatabaseHelper.instance.database;
    
    try {
      // Check if NIM already exists
      final existingMahasiswa = await db.query(
        'mahasiswa',
        where: 'nim = ?',
        whereArgs: [nim],
      );
      
      if (existingMahasiswa.isNotEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('NIM sudah terdaftar')),
          );
        }
        return;
      }

      // Insert new mahasiswa
      final mahasiswaId = await db.insert('mahasiswa', {
        'nama': nama,
        'nim': nim,
        'prodi_id': prodiId,
        'angkatan_id': angkatanId,
        'email': email,
        'no_hp': noHp,
      });

      // Add to mata kuliah
      await db.insert('mata_kuliah_mahasiswa', {
        'mata_kuliah_id': widget.mataKuliahId,
        'mahasiswa_id': mahasiswaId,
      });

      // Create initial nilai record
      await db.insert('nilai', {
        'mata_kuliah_id': widget.mataKuliahId,
        'mahasiswa_id': mahasiswaId,
        'tugas': 0,
        'uts': 0,
        'uas': 0,
        'presensi': 0,
        'nilai_akhir': 0,
        'grade': 'E',
      });

      _loadMahasiswa();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$nama berhasil ditambahkan ke mata kuliah')),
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

  Future<void> _removeMahasiswa(Mahasiswa mahasiswa) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Mahasiswa'),
        content: Text('Apakah Anda yakin ingin menghapus ${mahasiswa.nama} dari mata kuliah ini?'),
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
        await db.delete(
          'mata_kuliah_mahasiswa',
          where: 'mata_kuliah_id = ? AND mahasiswa_id = ?',
          whereArgs: [widget.mataKuliahId, mahasiswa.id],
        );

        // Delete nilai record
        await db.delete(
          'nilai',
          where: 'mata_kuliah_id = ? AND mahasiswa_id = ?',
          whereArgs: [widget.mataKuliahId, mahasiswa.id],
        );

        _loadMahasiswa();
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${mahasiswa.nama} berhasil dihapus')),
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
