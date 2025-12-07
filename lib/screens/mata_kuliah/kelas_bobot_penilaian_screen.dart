import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../helpers/database_helper.dart';

class KelasBobotPenilaianScreen extends StatefulWidget {
  final int kelasId;
  final String namaKelas;

  const KelasBobotPenilaianScreen({
    super.key,
    required this.kelasId,
    required this.namaKelas,
  });

  @override
  State<KelasBobotPenilaianScreen> createState() => _KelasBobotPenilaianScreenState();
}

class _KelasBobotPenilaianScreenState extends State<KelasBobotPenilaianScreen> {
  bool _isLoading = true;
  final _formKey = GlobalKey<FormState>();
  
  final _bobotTugasController = TextEditingController();
  final _bobotUTSController = TextEditingController();
  final _bobotUASController = TextEditingController();
  final _bobotPresensiController = TextEditingController();
  final _bobotProsesKerjaController = TextEditingController();
  final _bobotHasilKerjaController = TextEditingController();
  
  // Skala penilaian
  String _skalaPenilaian = 'ABCDE'; // Default skala penilaian
  final List<String> _skalaOptions = ['ABCDE', '1-100', '1.0-4.0'];
  
  @override
  void initState() {
    super.initState();
    _loadData();
  }
  
  @override
  void dispose() {
    _bobotTugasController.dispose();
    _bobotUTSController.dispose();
    _bobotUASController.dispose();
    _bobotPresensiController.dispose();
    _bobotProsesKerjaController.dispose();
    _bobotHasilKerjaController.dispose();
    super.dispose();
  }
  
  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final bobotData = await DatabaseHelper.instance.getBobotPenilaianByKelas(widget.kelasId);
      
      setState(() {
        // Jika data ada di database, gunakan data tersebut
        // Jika tidak ada, gunakan nilai default
        if (bobotData != null) {
          _bobotTugasController.text = bobotData['tugas'].toString();
          _bobotUTSController.text = bobotData['uts'].toString();
          _bobotUASController.text = bobotData['uas'].toString();
          _bobotPresensiController.text = bobotData['presensi'].toString();
          _bobotProsesKerjaController.text = (bobotData['proses_kerja'] ?? 20.0).toString();
          _bobotHasilKerjaController.text = (bobotData['hasil_kerja'] ?? 30.0).toString();
          
          // Mengambil skala penilaian dari database
          _skalaPenilaian = bobotData['skala_penilaian'] as String? ?? 'ABCDE';
        } else {
          // Set nilai default sesuai permintaan
          _bobotProsesKerjaController.text = '20'; // Proses Kerja = 20%
          _bobotHasilKerjaController.text = '30';  // Hasil Kerja = 30%
          _bobotPresensiController.text = '10';    // Kehadiran = 10%
          _bobotTugasController.text = '5';        // Tugas = 5%
          _bobotUTSController.text = '15';         // UTS = 15%
          _bobotUASController.text = '20';         // UAS = 20%
          
          _skalaPenilaian = 'ABCDE';
        }
        
        _isLoading = false;
      });
    } catch (e) {
      // Jika terjadi error, set nilai default
      setState(() {
        _bobotProsesKerjaController.text = '20'; // Proses Kerja = 20%
        _bobotHasilKerjaController.text = '30';  // Hasil Kerja = 30%
        _bobotPresensiController.text = '10';    // Kehadiran = 10%
        _bobotTugasController.text = '5';        // Tugas = 5%
        _bobotUTSController.text = '15';         // UTS = 15%
        _bobotUASController.text = '20';         // UAS = 20%
        
        _skalaPenilaian = 'ABCDE';
        _isLoading = false;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Menggunakan nilai default. Error: $e')),
        );
      }
    }
  }
  
  void _setDefaultValues() {
    setState(() {
      _bobotProsesKerjaController.text = '20'; // Proses Kerja = 20%
      _bobotHasilKerjaController.text = '30';  // Hasil Kerja = 30%
      _bobotPresensiController.text = '10';    // Kehadiran = 10%
      _bobotTugasController.text = '5';        // Tugas = 5%
      _bobotUTSController.text = '15';         // UTS = 15%
      _bobotUASController.text = '20';         // UAS = 20%
    });
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Nilai bobot telah direset ke nilai default')),
    );
  }

  Future<void> _saveBobot() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => _isLoading = true);
    
    try {
      final bobotTugas = double.parse(_bobotTugasController.text);
      final bobotUTS = double.parse(_bobotUTSController.text);
      final bobotUAS = double.parse(_bobotUASController.text);
      final bobotPresensi = double.parse(_bobotPresensiController.text);
      final bobotProsesKerja = double.parse(_bobotProsesKerjaController.text);
      final bobotHasilKerja = double.parse(_bobotHasilKerjaController.text);
      
      await DatabaseHelper.instance.updateBobotPenilaian(
        widget.kelasId,
        bobotTugas: bobotTugas,
        bobotUts: bobotUTS,
        bobotUas: bobotUAS,
        bobotPresensi: bobotPresensi,
        bobotProsesKerja: bobotProsesKerja,
        bobotHasilKerja: bobotHasilKerja,
      );
      
      // Update skala penilaian
      await DatabaseHelper.instance.updateSkalaPenilaian(
        widget.kelasId,
        _skalaPenilaian,
      );
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Bobot dan skala penilaian berhasil disimpan')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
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
        title: Text('Bobot Penilaian - ${widget.namaKelas}'),
        actions: [
          if (!_isLoading)
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _setDefaultValues,
              tooltip: 'Reset ke Nilai Default',
            ),
          if (!_isLoading)
            IconButton(
              icon: const Icon(Icons.save),
              onPressed: _saveBobot,
              tooltip: 'Simpan Bobot',
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildForm(),
    );
  }
  
  Widget _buildForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Konfigurasi Bobot Penilaian',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Total bobot harus berjumlah 100%',
              style: TextStyle(
                fontSize: 14,
                fontStyle: FontStyle.italic,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.info_outline, size: 16, color: Colors.blue.shade700),
                      const SizedBox(width: 8),
                      Text(
                        'Nilai Default Bobot Penilaian:',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue.shade700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Proses Kerja: 20% • Hasil Kerja: 30% • Kehadiran: 10%\nTugas: 5% • UTS: 15% • UAS: 20%',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Gunakan tombol refresh (↻) di atas untuk reset ke nilai default',
                    style: TextStyle(
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                      color: Colors.blue.shade600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            
            // Bobot Proses Kerja
            TextFormField(
              controller: _bobotProsesKerjaController,
              decoration: const InputDecoration(
                labelText: 'Bobot Proses Kerja (%)',
                border: OutlineInputBorder(),
                suffixText: '%',
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
              ],
              validator: _validateBobot,
            ),
            const SizedBox(height: 16),
            
            // Bobot Hasil Kerja
            TextFormField(
              controller: _bobotHasilKerjaController,
              decoration: const InputDecoration(
                labelText: 'Bobot Hasil Kerja (%)',
                border: OutlineInputBorder(),
                suffixText: '%',
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
              ],
              validator: _validateBobot,
            ),
            const SizedBox(height: 16),
            
            // Bobot Kehadiran (Presensi)
            TextFormField(
              controller: _bobotPresensiController,
              decoration: const InputDecoration(
                labelText: 'Bobot Kehadiran (%)',
                border: OutlineInputBorder(),
                suffixText: '%',
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
              ],
              validator: _validateBobot,
            ),
            const SizedBox(height: 16),
            
            // Bobot Tugas
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _bobotTugasController,
                  decoration: const InputDecoration(
                    labelText: 'Bobot Tugas (%)',
                    border: OutlineInputBorder(),
                    suffixText: '%',
                  ),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
                  ],
                  validator: _validateBobot,
                ),
                const SizedBox(height: 4),
                Text(
                  'Catatan: Tugas = (0.5 × TB) + (0.5 × R), TB = Tugas Besar, R = Rata-rata Tugas Biasa',
                  style: TextStyle(
                    fontSize: 11,
                    fontStyle: FontStyle.italic,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Bobot UTS
            TextFormField(
              controller: _bobotUTSController,
              decoration: const InputDecoration(
                labelText: 'Bobot UTS (%)',
                border: OutlineInputBorder(),
                suffixText: '%',
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
              ],
              validator: _validateBobot,
            ),
            const SizedBox(height: 16),
            
            // Bobot UAS
            TextFormField(
              controller: _bobotUASController,
              decoration: const InputDecoration(
                labelText: 'Bobot UAS (%)',
                border: OutlineInputBorder(),
                suffixText: '%',
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
              ],
              validator: _validateBobot,
            ),
            const SizedBox(height: 24),
            
            // Total calculation
            // Skala Penilaian
            const SizedBox(height: 24),
            const Text(
              'Skala Penilaian',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(4),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: _skalaPenilaian,
                  onChanged: (String? newValue) {
                    if (newValue != null) {
                      setState(() {
                        _skalaPenilaian = newValue;
                      });
                    }
                  },
                  items: _skalaOptions.map<DropdownMenuItem<String>>((String value) {
                    String label;
                    switch (value) {
                      case 'ABCDE':
                        label = 'Huruf (A, B, C, D, E)';
                        break;
                      case '1-100':
                        label = 'Angka (1-100)';
                        break;
                      case '1.0-4.0':
                        label = 'Indeks (1.0-4.0)';
                        break;
                      default:
                        label = value;
                    }
                    
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(label),
                    );
                  }).toList(),
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Skala penilaian akan diterapkan ke semua nilai mahasiswa dalam kelas ini',
              style: TextStyle(
                fontSize: 12,
                fontStyle: FontStyle.italic,
                color: Colors.grey,
              ),
            ),
            
            _buildTotalCard(),
            
            const SizedBox(height: 24),
            
            // Save button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _saveBobot,
                icon: const Icon(Icons.save),
                label: const Text('SIMPAN BOBOT & SKALA PENILAIAN'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  String? _validateBobot(String? value) {
    if (value == null || value.isEmpty) {
      return 'Bobot tidak boleh kosong';
    }
    
    final bobotValue = double.tryParse(value);
    if (bobotValue == null) {
      return 'Format angka tidak valid';
    }
    
    if (bobotValue < 0 || bobotValue > 100) {
      return 'Bobot harus antara 0-100%';
    }
    
    return null;
  }
  
  Widget _buildTotalCard() {
    double totalBobot = 0;
    try {
      totalBobot += double.tryParse(_bobotTugasController.text) ?? 0;
      totalBobot += double.tryParse(_bobotUTSController.text) ?? 0;
      totalBobot += double.tryParse(_bobotUASController.text) ?? 0;
      totalBobot += double.tryParse(_bobotPresensiController.text) ?? 0;
      totalBobot += double.tryParse(_bobotProsesKerjaController.text) ?? 0;
      totalBobot += double.tryParse(_bobotHasilKerjaController.text) ?? 0;
    } catch (_) {
      // Ignore parsing errors
    }
    
    final isValid = (totalBobot - 100).abs() < 0.001; // Allow tiny rounding errors
    
    return Card(
      color: isValid ? Colors.green.shade50 : Colors.red.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Total Bobot:',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            Row(
              children: [
                Text(
                  '$totalBobot%',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isValid ? Colors.green.shade700 : Colors.red.shade700,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  isValid ? Icons.check_circle : Icons.error,
                  color: isValid ? Colors.green.shade700 : Colors.red.shade700,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
