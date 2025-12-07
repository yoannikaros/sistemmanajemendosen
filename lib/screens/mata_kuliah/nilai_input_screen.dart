import 'package:flutter/material.dart';
import '../../helpers/database_helper.dart';
import '../../models/nilai.dart';

class NilaiInputScreen extends StatefulWidget {
  final int mataKuliahId;
  final String namaMataKuliah;

  const NilaiInputScreen({
    super.key,
    required this.mataKuliahId,
    required this.namaMataKuliah,
  });

  @override
  State<NilaiInputScreen> createState() => _NilaiInputScreenState();
}

class _NilaiInputScreenState extends State<NilaiInputScreen> {
  List<Nilai> _nilaiList = [];
  bool _isLoading = true;
  String _selectedKomponen = 'tugas';

  final List<Map<String, String>> _komponenNilai = [
    {'key': 'tugas', 'label': 'Tugas (30%)'},
    {'key': 'uts', 'label': 'UTS (30%)'},
    {'key': 'uas', 'label': 'UAS (35%)'},
    {'key': 'presensi', 'label': 'Presensi (5%)'},
  ];

  @override
  void initState() {
    super.initState();
    _loadNilai();
  }

  Future<void> _loadNilai() async {
    setState(() => _isLoading = true);
    
    final db = await DatabaseHelper.instance.database;
    final result = await db.rawQuery('''
      SELECT n.*, m.nama as nama_mahasiswa, m.nim
      FROM nilai n
      JOIN mahasiswa m ON n.mahasiswa_id = m.id
      WHERE n.mata_kuliah_id = ?
      ORDER BY m.nama
    ''', [widget.mataKuliahId]);

    setState(() {
      _nilaiList = result.map((map) => Nilai.fromMap(map)).toList();
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Input Nilai - ${widget.namaMataKuliah}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _saveAllNilai,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _nilaiList.isEmpty
              ? _buildEmptyState()
              : _buildContent(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.grade_outlined,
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
            'Tambahkan mahasiswa terlebih dahulu',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    return Column(
      children: [
        // Komponen selector
        Card(
          margin: const EdgeInsets.all(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pilih Komponen Nilai',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: _komponenNilai.map((komponen) {
                    final isSelected = _selectedKomponen == komponen['key'];
                    return FilterChip(
                      label: Text(komponen['label']!),
                      selected: isSelected,
                      onSelected: (selected) {
                        setState(() {
                          _selectedKomponen = komponen['key']!;
                        });
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
        
        // Nilai list
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _nilaiList.length,
            itemBuilder: (context, index) {
              final nilai = _nilaiList[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: _getGradeColor(nilai.grade ?? 'E'),
                    child: Text(
                      nilai.grade ?? 'E',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Text(
                    nilai.namaMahasiswa ?? 'Unknown',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text('NIM: ${nilai.nim}'),
                  trailing: SizedBox(
                    width: 80,
                    child: TextFormField(
                      initialValue: _getCurrentValue(nilai).toString(),
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                      ),
                      onChanged: (value) {
                        final newValue = double.tryParse(value) ?? 0;
                        _updateNilai(index, newValue);
                      },
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  double _getCurrentValue(Nilai nilai) {
    switch (_selectedKomponen) {
      case 'tugas':
        return nilai.tugas;
      case 'uts':
        return nilai.uts;
      case 'uas':
        return nilai.uas;
      case 'presensi':
        return nilai.presensi;
      default:
        return 0;
    }
  }

  void _updateNilai(int index, double newValue) {
    setState(() {
      final nilai = _nilaiList[index];
      switch (_selectedKomponen) {
        case 'tugas':
          _nilaiList[index] = Nilai(
            id: nilai.id,
            mataKuliahId: nilai.mataKuliahId,
            mahasiswaId: nilai.mahasiswaId,
            tugas: newValue,
            uts: nilai.uts,
            uas: nilai.uas,
            presensi: nilai.presensi,
            namaMahasiswa: nilai.namaMahasiswa,
            nim: nilai.nim,
          );
          break;
        case 'uts':
          _nilaiList[index] = Nilai(
            id: nilai.id,
            mataKuliahId: nilai.mataKuliahId,
            mahasiswaId: nilai.mahasiswaId,
            tugas: nilai.tugas,
            uts: newValue,
            uas: nilai.uas,
            presensi: nilai.presensi,
            namaMahasiswa: nilai.namaMahasiswa,
            nim: nilai.nim,
          );
          break;
        case 'uas':
          _nilaiList[index] = Nilai(
            id: nilai.id,
            mataKuliahId: nilai.mataKuliahId,
            mahasiswaId: nilai.mahasiswaId,
            tugas: nilai.tugas,
            uts: nilai.uts,
            uas: newValue,
            presensi: nilai.presensi,
            namaMahasiswa: nilai.namaMahasiswa,
            nim: nilai.nim,
          );
          break;
        case 'presensi':
          _nilaiList[index] = Nilai(
            id: nilai.id,
            mataKuliahId: nilai.mataKuliahId,
            mahasiswaId: nilai.mahasiswaId,
            tugas: nilai.tugas,
            uts: nilai.uts,
            uas: nilai.uas,
            presensi: newValue,
            namaMahasiswa: nilai.namaMahasiswa,
            nim: nilai.nim,
          );
          break;
      }
      
      // Recalculate nilai akhir and grade
      final updatedNilai = _nilaiList[index];
      final nilaiAkhir = Nilai.calculateNilaiAkhir(
        tugas: updatedNilai.tugas,
        uts: updatedNilai.uts,
        uas: updatedNilai.uas,
        presensi: updatedNilai.presensi,
      );
      final grade = Nilai.calculateGrade(nilaiAkhir);
      
      _nilaiList[index] = Nilai(
        id: updatedNilai.id,
        mataKuliahId: updatedNilai.mataKuliahId,
        mahasiswaId: updatedNilai.mahasiswaId,
        tugas: updatedNilai.tugas,
        uts: updatedNilai.uts,
        uas: updatedNilai.uas,
        presensi: updatedNilai.presensi,
        nilaiAkhir: nilaiAkhir,
        grade: grade,
        namaMahasiswa: updatedNilai.namaMahasiswa,
        nim: updatedNilai.nim,
      );
    });
  }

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

  Future<void> _saveAllNilai() async {
    final db = await DatabaseHelper.instance.database;
    
    try {
      for (final nilai in _nilaiList) {
        await db.update(
          'nilai',
          nilai.toMap(),
          where: 'id = ?',
          whereArgs: [nilai.id],
        );
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Semua nilai berhasil disimpan')),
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
