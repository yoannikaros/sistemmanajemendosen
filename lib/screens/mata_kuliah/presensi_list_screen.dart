import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../helpers/database_helper.dart';

class PresensiListScreen extends StatefulWidget {
  final int mataKuliahId;
  final String namaMataKuliah;

  const PresensiListScreen({
    super.key,
    required this.mataKuliahId,
    required this.namaMataKuliah,
  });

  @override
  State<PresensiListScreen> createState() => _PresensiListScreenState();
}

class _PresensiListScreenState extends State<PresensiListScreen> {
  List<Map<String, dynamic>> _pertemuanList = [];
  List<Map<String, dynamic>> _mahasiswaList = [];
  Map<String, dynamic> _stats = {};
  bool _isLoading = true;
  int? _selectedPertemuanId;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    
    // Load pertemuan list
    final pertemuanData = await DatabaseHelper.instance.getPertemuanByMataKuliah(widget.mataKuliahId);
    
    // Load stats
    final statsData = await DatabaseHelper.instance.getPresensiStats(widget.mataKuliahId);
    
    setState(() {
      _pertemuanList = pertemuanData;
      _stats = statsData;
      _isLoading = false;
    });
  }

  Future<void> _loadMahasiswaForPresensi() async {
    if (_selectedPertemuanId == null) return;
    
    final mahasiswaData = await DatabaseHelper.instance.getMahasiswaForPresensi(
      widget.mataKuliahId,
      _selectedPertemuanId!,
    );
    
    setState(() {
      _mahasiswaList = mahasiswaData;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Presensi - ${widget.namaMataKuliah}'),
        actions: [
          if (_selectedPertemuanId != null)
            IconButton(
              icon: const Icon(Icons.save),
              onPressed: _saveAllPresensi,
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildContent(),
    );
  }

  Widget _buildContent() {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 80),
        child: Column(
          children: [
          // Stats card
          Card(
            margin: const EdgeInsets.all(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Statistik Presensi',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatItem('Pertemuan', _stats['total_pertemuan']?.toString() ?? '0'),
                      _buildStatItem('Mahasiswa', _stats['total_mahasiswa']?.toString() ?? '0'),
                      _buildStatItem('Total Hadir', _stats['total_kehadiran']?.toString() ?? '0'),
                    ],
                  ),
                ],
              ),
            ),
          ),
          
          // Filter dropdown
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pilih Pertemuan',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    value: _selectedPertemuanId,
                    decoration: const InputDecoration(
                      labelText: 'Pilih Pertemuan untuk Input Presensi',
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
                      setState(() {
                        _selectedPertemuanId = value;
                      });
                      if (value != null) {
                        _loadMahasiswaForPresensi();
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Mahasiswa list for presensi
          _selectedPertemuanId == null
              ? _buildSelectPertemuanPrompt()
              : _mahasiswaList.isEmpty
                  ? const SizedBox(
                      height: 200,
                      child: Center(child: CircularProgressIndicator()),
                    )
                  : _buildMahasiswaList(),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.blue,
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildSelectPertemuanPrompt() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.how_to_reg_outlined,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'Pilih pertemuan untuk input presensi',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMahasiswaList() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: _mahasiswaList.asMap().entries.map((entry) {
          final index = entry.key;
          final mahasiswa = entry.value;
          final isHadir = mahasiswa['hadir'] == 1;
          
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: isHadir ? Colors.green : Colors.red,
                child: Icon(
                  isHadir ? Icons.check : Icons.close,
                  color: Colors.white,
                ),
              ),
              title: Text(
                mahasiswa['nama'],
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text('NIM: ${mahasiswa['nim']}'),
              trailing: Switch(
                value: isHadir,
                onChanged: (value) {
                  setState(() {
                    _mahasiswaList[index]['hadir'] = value ? 1 : 0;
                  });
                },
                activeColor: Colors.green,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Future<void> _saveAllPresensi() async {
    if (_selectedPertemuanId == null) return;
    
    try {
      for (final mahasiswa in _mahasiswaList) {
        await DatabaseHelper.instance.updatePresensi(
          _selectedPertemuanId!,
          mahasiswa['id'] as int,
          mahasiswa['hadir'] == 1,
        );
      }
      
      // Reload stats
      final statsData = await DatabaseHelper.instance.getPresensiStats(widget.mataKuliahId);
      setState(() {
        _stats = statsData;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Presensi berhasil disimpan')),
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
