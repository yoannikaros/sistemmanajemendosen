import 'package:flutter/material.dart';
import '../../helpers/database_helper.dart';
import '../../models/kriteria_penilaian.dart';

class PenilaianPengujiScreen extends StatefulWidget {
  final int bimbinganId;
  final String judulSkripsi;
  final String namaMahasiswa;
  final String? tahapan;

  const PenilaianPengujiScreen({
    super.key,
    required this.bimbinganId,
    required this.judulSkripsi,
    required this.namaMahasiswa,
    this.tahapan,
  });

  @override
  State<PenilaianPengujiScreen> createState() => _PenilaianPengujiScreenState();
}

class _PenilaianPengujiScreenState extends State<PenilaianPengujiScreen> {
  List<KriteriaPenilaian> _kriteriaList = [];
  List<PenilaianPenguji> _penilaianList = [];
  Map<int, TextEditingController> _nilaiControllers = {};
  Map<int, TextEditingController> _catatanControllers = {};
  bool _isLoading = true;
  bool _isSaving = false;
  Map<String, dynamic>? _finalScore;
  String? _currentTahapan;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    for (var controller in _nilaiControllers.values) {
      controller.dispose();
    }
    for (var controller in _catatanControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    
    try {
      // Load bimbingan data to get current tahapan
      final db = await DatabaseHelper.instance.database;
      final bimbinganResult = await db.query(
        'bimbingan_skripsi',
        where: 'id = ?',
        whereArgs: [widget.bimbinganId],
      );
      
      if (bimbinganResult.isNotEmpty) {
        _currentTahapan = bimbinganResult.first['tahapan'] as String?;
      }
      
      // Load kriteria penilaian
      final kriteriaData = await DatabaseHelper.instance.getAllKriteriaPenilaian();
      _kriteriaList = kriteriaData.map((data) => KriteriaPenilaian.fromMap(data)).toList();
      
      // Load existing penilaian for current tahapan
      final penilaianData = await DatabaseHelper.instance.getPenilaianPengujiByBimbingan(
        widget.bimbinganId,
        tahapan: _currentTahapan
      );
      _penilaianList = penilaianData.map((data) => PenilaianPenguji.fromMap(data)).toList();
      
      // Initialize controllers
      _nilaiControllers.clear();
      _catatanControllers.clear();
      
      for (var kriteria in _kriteriaList) {
        final existingPenilaian = _penilaianList.firstWhere(
          (p) => p.kriteriaPenilaianId == kriteria.id,
          orElse: () => PenilaianPenguji(
            bimbinganSkripsiId: widget.bimbinganId,
            kriteriaPenilaianId: kriteria.id!,
            nilai: 0,
            catatan: '',
          ),
        );
        
        _nilaiControllers[kriteria.id!] = TextEditingController(
          text: existingPenilaian.nilai > 0 ? existingPenilaian.nilai.toString() : '',
        );
        _catatanControllers[kriteria.id!] = TextEditingController(
          text: existingPenilaian.catatan,
        );
      }
      
      // Calculate final score for current tahapan
      _finalScore = await DatabaseHelper.instance.calculateFinalScore(
        widget.bimbinganId,
        tahapan: _currentTahapan
      );
      
      setState(() => _isLoading = false);
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _savePenilaian() async {
    setState(() => _isSaving = true);
    
    try {
      List<Map<String, dynamic>> penilaianList = [];
      
      for (var kriteria in _kriteriaList) {
        final nilaiText = _nilaiControllers[kriteria.id!]?.text ?? '';
        final catatan = _catatanControllers[kriteria.id!]?.text ?? '';
        
        if (nilaiText.isNotEmpty) {
          final nilai = double.tryParse(nilaiText) ?? 0;
          if (nilai >= 0 && nilai <= 100) {
            penilaianList.add({
              'kriteria_penilaian_id': kriteria.id,
              'nilai': nilai,
              'catatan': catatan,
            });
          }
        }
      }
      
      await DatabaseHelper.instance.savePenilaianPenguji(
        widget.bimbinganId, 
        penilaianList, 
        tahapan: _currentTahapan
      );
      
      // Reload data to update final score
      await _loadData();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Penilaian berhasil disimpan')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      setState(() => _isSaving = false);
    }
  }

  String _getGradeDescription(String grade) {
    switch (grade) {
      case 'A': return '80 - 100 (Sangat Baik)';
      case 'AB': return '75 - 79,99 (Baik Sekali)';
      case 'B': return '70 - 74,99 (Baik)';
      case 'BC': return '65 - 69,99 (Cukup Baik)';
      case 'C': return '60 - 64,99 (Cukup)';
      case 'CD': return '55 - 59,99 (Kurang Baik)';
      case 'D': return '40 - 54,99 (Kurang)';
      case 'E': return '0 - 39,99 (Sangat Kurang)';
      default: return '';
    }
  }

  Color _getGradeColor(String grade) {
    switch (grade) {
      case 'A': return Colors.green[700]!;
      case 'AB': return Colors.green[600]!;
      case 'B': return Colors.green[500]!;
      case 'BC': return Colors.orange[600]!;
      case 'C': return Colors.orange[500]!;
      case 'CD': return Colors.orange[400]!;
      case 'D': return Colors.red[400]!;
      case 'E': return Colors.red[600]!;
      default: return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tahapanText = _currentTahapan ?? widget.tahapan ?? '';
    final titleText = tahapanText.isNotEmpty 
        ? 'Penilaian Penguji - $tahapanText'
        : 'Penilaian Penguji';
    
    return Scaffold(
      appBar: AppBar(
        title: Text(titleText),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
        actions: [
          if (!_isLoading)
            IconButton(
              onPressed: _isSaving ? null : _savePenilaian,
              icon: _isSaving 
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Icon(Icons.save),
              tooltip: 'Simpan Penilaian',
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header Info
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Informasi Skripsi',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 12),
                          _buildInfoRow('Mahasiswa', widget.namaMahasiswa),
                          _buildInfoRow('Judul', widget.judulSkripsi),
                          if (_currentTahapan != null)
                            _buildInfoRow('Tahapan', _currentTahapan!),
                        ],
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Final Score Card
                  if (_finalScore != null && _finalScore!['jumlah_kriteria'] > 0)
                    Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Hasil Penilaian',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Nilai Akhir',
                                      style: TextStyle(
                                        color: Colors.grey[600],
                                        fontSize: 14,
                                      ),
                                    ),
                                    Text(
                                      '${_finalScore!['nilai_akhir'].toStringAsFixed(2)}',
                                      style: const TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _getGradeColor(_finalScore!['grade']),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    _finalScore!['grade'],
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
                            Text(
                              _getGradeDescription(_finalScore!['grade']),
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  
                  const SizedBox(height: 16),
                  
                  // Kriteria Penilaian
                  Text(
                    'Kriteria Penilaian',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  
                  if (_kriteriaList.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                          child: Column(
                            children: [
                              Icon(
                                Icons.assessment_outlined,
                                size: 48,
                                color: Colors.grey[400],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Belum ada kriteria penilaian',
                                style: TextStyle(color: Colors.grey[600]),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else
                    ..._kriteriaList.map((kriteria) => _buildKriteriaCard(kriteria)),
                ],
              ),
            ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.grey,
              ),
            ),
          ),
          const Text(': '),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKriteriaCard(KriteriaPenilaian kriteria) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    kriteria.nama,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Bobot: ${kriteria.bobot}%',
                    style: TextStyle(
                      color: Theme.of(context).primaryColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            
            if (kriteria.deskripsi.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                kriteria.deskripsi,
                style: TextStyle(
                  color: Colors.grey[600],
                  height: 1.4,
                ),
              ),
            ],
            
            const SizedBox(height: 16),
            
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _nilaiControllers[kriteria.id!],
                    decoration: const InputDecoration(
                      labelText: 'Nilai (0-100)',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    keyboardType: TextInputType.number,
                    onChanged: (value) {
                      // Auto-save when value changes
                      final nilai = double.tryParse(value);
                      if (nilai != null && nilai >= 0 && nilai <= 100) {
                        // Optionally implement auto-save here
                      }
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    controller: _catatanControllers[kriteria.id!],
                    decoration: const InputDecoration(
                      labelText: 'Catatan',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    maxLines: 2,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}