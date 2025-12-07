import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../helpers/database_helper.dart';
import '../../models/semester.dart';

class SemesterManagementScreen extends StatefulWidget {
  const SemesterManagementScreen({super.key});

  @override
  State<SemesterManagementScreen> createState() => _SemesterManagementScreenState();
}

class _SemesterManagementScreenState extends State<SemesterManagementScreen> {
  List<Semester> _semesterList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSemester();
  }

  Future<void> _loadSemester() async {
    setState(() => _isLoading = true);
    
    final db = await DatabaseHelper.instance.database;
    final result = await db.query('semester', orderBy: 'tahun_akademik DESC, nama');

    setState(() {
      _semesterList = result.map((map) => Semester.fromMap(map)).toList();
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Semester'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _semesterList.isEmpty
              ? _buildEmptyState()
              : _buildSemesterList(),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showSemesterDialog(),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.calendar_today_outlined,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'Belum ada semester',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSemesterList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _semesterList.length,
      itemBuilder: (context, index) {
        final semester = _semesterList[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: semester.isActive ? Colors.green : Colors.grey,
              child: Icon(
                semester.isActive ? Icons.check : Icons.pause,
                color: Colors.white,
              ),
            ),
            title: Text(
              '${semester.nama} ${semester.tahunAkademik}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (semester.tanggalMulai != null && semester.tanggalSelesai != null)
                  Text(
                    '${DateFormat('dd MMM yyyy').format(DateTime.parse(semester.tanggalMulai!))} - ${DateFormat('dd MMM yyyy').format(DateTime.parse(semester.tanggalSelesai!))}',
                  ),
                Container(
                  margin: const EdgeInsets.only(top: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: semester.isActive ? Colors.green : Colors.grey,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    semester.isActive ? 'Aktif' : 'Tidak Aktif',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            trailing: PopupMenuButton(
              itemBuilder: (context) => [
                if (!semester.isActive)
                  const PopupMenuItem(
                    value: 'activate',
                    child: Text('Aktifkan'),
                  ),
                if (semester.isActive)
                  const PopupMenuItem(
                    value: 'deactivate',
                    child: Text('Nonaktifkan'),
                  ),
                const PopupMenuItem(
                  value: 'edit',
                  child: Text('Edit'),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Text('Hapus'),
                ),
              ],
              onSelected: (value) {
                switch (value) {
                  case 'activate':
                    _toggleSemesterStatus(semester, true);
                    break;
                  case 'deactivate':
                    _toggleSemesterStatus(semester, false);
                    break;
                  case 'edit':
                    _showSemesterDialog(semester: semester);
                    break;
                  case 'delete':
                    _deleteSemester(semester);
                    break;
                }
              },
            ),
          ),
        );
      },
    );
  }

  void _showSemesterDialog({Semester? semester}) {
    final namaController = TextEditingController(text: semester?.nama ?? '');
    final tahunController = TextEditingController(text: semester?.tahunAkademik ?? '');
    DateTime? tanggalMulai = semester?.tanggalMulai != null 
        ? DateTime.parse(semester!.tanggalMulai!) 
        : null;
    DateTime? tanggalSelesai = semester?.tanggalSelesai != null 
        ? DateTime.parse(semester!.tanggalSelesai!) 
        : null;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(semester == null ? 'Tambah Semester' : 'Edit Semester'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: namaController.text.isEmpty ? null : namaController.text,
                  decoration: const InputDecoration(
                    labelText: 'Nama Semester',
                    border: OutlineInputBorder(),
                  ),
                  items: ['Ganjil', 'Genap', 'Pendek'].map((nama) {
                    return DropdownMenuItem(
                      value: nama,
                      child: Text(nama),
                    );
                  }).toList(),
                  onChanged: (value) {
                    namaController.text = value ?? '';
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: tahunController,
                  decoration: const InputDecoration(
                    labelText: 'Tahun Akademik',
                    border: OutlineInputBorder(),
                    hintText: '2024/2025',
                  ),
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: tanggalMulai ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (date != null) {
                      setState(() {
                        tanggalMulai = date;
                      });
                    }
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Tanggal Mulai',
                      border: OutlineInputBorder(),
                      suffixIcon: Icon(Icons.calendar_today),
                    ),
                    child: Text(
                      tanggalMulai != null
                          ? DateFormat('dd MMMM yyyy', 'id_ID').format(tanggalMulai!)
                          : 'Pilih tanggal mulai',
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: tanggalSelesai ?? DateTime.now().add(const Duration(days: 120)),
                      firstDate: tanggalMulai ?? DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (date != null) {
                      setState(() {
                        tanggalSelesai = date;
                      });
                    }
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Tanggal Selesai',
                      border: OutlineInputBorder(),
                      suffixIcon: Icon(Icons.calendar_today),
                    ),
                    child: Text(
                      tanggalSelesai != null
                          ? DateFormat('dd MMMM yyyy', 'id_ID').format(tanggalSelesai!)
                          : 'Pilih tanggal selesai',
                    ),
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
            TextButton(
              onPressed: () async {
                if (namaController.text.isNotEmpty && tahunController.text.isNotEmpty) {
                  await _saveSemester(
                    semester?.id,
                    namaController.text,
                    tahunController.text,
                    tanggalMulai,
                    tanggalSelesai,
                    semester?.isActive ?? true,
                  );
                  if (mounted) Navigator.pop(context);
                }
              },
              child: const Text('SIMPAN'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveSemester(
    int? id,
    String nama,
    String tahunAkademik,
    DateTime? tanggalMulai,
    DateTime? tanggalSelesai,
    bool isActive,
  ) async {
    final db = await DatabaseHelper.instance.database;
    
    final semesterData = Semester(
      id: id,
      nama: nama,
      tahunAkademik: tahunAkademik,
      tanggalMulai: tanggalMulai?.toIso8601String(),
      tanggalSelesai: tanggalSelesai?.toIso8601String(),
      isActive: isActive,
    );

    try {
      if (id == null) {
        await db.insert('semester', semesterData.toMap());
      } else {
        await db.update(
          'semester',
          semesterData.toMap(),
          where: 'id = ?',
          whereArgs: [id],
        );
      }
      _loadSemester();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(id == null 
                ? 'Semester berhasil ditambahkan' 
                : 'Semester berhasil diperbarui'),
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

  Future<void> _toggleSemesterStatus(Semester semester, bool isActive) async {
    final db = await DatabaseHelper.instance.database;
    
    try {
      if (isActive) {
        // Deactivate all other semesters first
        await db.update(
          'semester',
          {'is_active': 0},
          where: 'id != ?',
          whereArgs: [semester.id],
        );
      }
      
      await db.update(
        'semester',
        {'is_active': isActive ? 1 : 0},
        where: 'id = ?',
        whereArgs: [semester.id],
      );
      
      _loadSemester();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isActive 
                ? 'Semester berhasil diaktifkan' 
                : 'Semester berhasil dinonaktifkan'),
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

  Future<void> _deleteSemester(Semester semester) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Semester'),
        content: Text('Apakah Anda yakin ingin menghapus ${semester.nama} ${semester.tahunAkademik}?'),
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
        await db.delete('semester', where: 'id = ?', whereArgs: [semester.id]);
        _loadSemester();
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Semester berhasil dihapus')),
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
