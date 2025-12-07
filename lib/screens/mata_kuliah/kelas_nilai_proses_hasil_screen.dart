import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../helpers/database_helper.dart';

enum JenisNilaiKerja { prosesKerja, hasilKerja }

class KelasNilaiProsesHasilScreen extends StatefulWidget {
  final int kelasId;
  final String namaKelas;
  final JenisNilaiKerja jenisNilai;

  const KelasNilaiProsesHasilScreen({
    super.key,
    required this.kelasId,
    required this.namaKelas,
    required this.jenisNilai,
  });

  @override
  State<KelasNilaiProsesHasilScreen> createState() => _KelasNilaiProsesHasilScreenState();
}

class _KelasNilaiProsesHasilScreenState extends State<KelasNilaiProsesHasilScreen> {
  List<Map<String, dynamic>> _nilaiList = [];
  bool _isLoading = true;
  final Map<int, TextEditingController> _nilaiControllers = {};
  final Map<int, GlobalKey<FormFieldState>> _formFieldKeys = {};
  final Map<int, String> _nilaiABCDE = {}; // Untuk menyimpan nilai ABCDE
  
  // Untuk informasi skala penilaian
  String _skalaPenilaian = 'ABCDE'; // Default

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _nilaiControllers.values.forEach((controller) => controller.dispose());
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      // Pastikan kolom proses_kerja dan hasil_kerja ada
      await DatabaseHelper.instance.ensureProsesHasilKerjaColumns();
      
      // Ambil skala penilaian
      final bobotData = await DatabaseHelper.instance.getBobotPenilaianByKelas(widget.kelasId);
      if (bobotData != null) {
        setState(() {
          _skalaPenilaian = bobotData['skala_penilaian'] as String? ?? 'ABCDE';
        });
      }
      
      final nilaiData = await DatabaseHelper.instance.getMahasiswaByKelasWithNilai(
        widget.kelasId,
      );

      setState(() {
        _nilaiList = nilaiData;
        _isLoading = false;
      });

      // Initialize controllers for each student
      for (var data in _nilaiList) {
        final mahasiswaId = data['mahasiswa_id'] as int;
        
        // Get the nilai field based on the type of nilai
        final nilaiField = widget.jenisNilai == JenisNilaiKerja.prosesKerja ? 'proses_kerja' : 'hasil_kerja';
        final nilai = data[nilaiField] != null ? (data[nilaiField] as num).toDouble() : null;

        _nilaiControllers[mahasiswaId] = TextEditingController(
          text: nilai?.toString() ?? '',
        );
        
        // Jika skala ABCDE, konversi nilai angka ke huruf
        if (_skalaPenilaian == 'ABCDE' && nilai != null) {
          _nilaiABCDE[mahasiswaId] = _konversiAngkaKeABCDE(nilai);
        }
        
        _formFieldKeys[mahasiswaId] = GlobalKey<FormFieldState>();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveNilai(int mahasiswaId) async {
    try {
      // Validate input
      if (_formFieldKeys[mahasiswaId]?.currentState?.validate() != true) {
        return;
      }

      final nilaiStr = _nilaiControllers[mahasiswaId]?.text ?? '';
      if (nilaiStr.isEmpty) {
        return; // If nilai is empty, no need to save
      }

      // Konversi nilai berdasarkan skala penilaian
      double validNilai;
      
      switch (_skalaPenilaian) {
        case 'ABCDE':
          validNilai = _konversiABCDEkeAngka(_nilaiABCDE[mahasiswaId] ?? '');
          break;
        case '1-100':
          final nilai = double.tryParse(nilaiStr) ?? 0.0;
          validNilai = nilai.clamp(1.0, 100.0);
          break;
        case '1.0-4.0':
          // Konversi indeks 0.0-4.0 ke skala 0-100
          final nilai = double.tryParse(nilaiStr) ?? 0.0;
          if (nilai < 0.0 || nilai > 4.0) {
            setState(() => _isLoading = false);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Nilai indeks harus antara 0.0-4.0'),
                duration: Duration(seconds: 2),
              ),
            );
            return;
          }
          validNilai = (nilai / 4.0) * 100.0;
          break;
        default:
          final nilai = double.tryParse(nilaiStr) ?? 0.0;
          validNilai = nilai.clamp(0.0, 100.0);
          break;
      }

      // Choose the right method based on nilai type
      if (widget.jenisNilai == JenisNilaiKerja.prosesKerja) {
        await DatabaseHelper.instance.updateNilaiProsesKerja(
          widget.kelasId,
          mahasiswaId,
          validNilai,
        );
      } else {
        await DatabaseHelper.instance.updateNilaiHasilKerja(
          widget.kelasId,
          mahasiswaId,
          validNilai,
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Nilai berhasil disimpan')),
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

  Future<void> _saveAllNilai() async {
    bool hasError = false;

    // Validate all fields first
    bool allValid = true;
    _formFieldKeys.forEach((_, key) {
      if (key.currentState?.validate() != true) {
        allValid = false;
      }
    });

    if (!allValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ada nilai yang tidak valid')),
      );
      return;
    }

    // Show loading indicator
    setState(() => _isLoading = true);

    try {
      for (var data in _nilaiList) {
        final mahasiswaId = data['mahasiswa_id'] as int;

        final nilaiStr = _nilaiControllers[mahasiswaId]?.text ?? '';
        if (nilaiStr.isEmpty) continue; // Skip empty values

        // Konversi nilai berdasarkan skala penilaian
        double validNilai;
        
        switch (_skalaPenilaian) {
          case 'ABCDE':
            validNilai = _konversiABCDEkeAngka(_nilaiABCDE[mahasiswaId] ?? '');
            break;
          case '1-100':
            final nilai = double.tryParse(nilaiStr) ?? 0.0;
            validNilai = nilai.clamp(1.0, 100.0);
            break;
          case '1.0-4.0':
            final nilai = double.tryParse(nilaiStr) ?? 0.0;
            if (nilai < 0.0 || nilai > 4.0) {
              hasError = true;
              continue;
            }
            validNilai = (nilai / 4.0) * 100.0;
            break;
          default:
            final nilai = double.tryParse(nilaiStr) ?? 0.0;
            validNilai = nilai.clamp(0.0, 100.0);
            break;
        }

        // Choose the right method based on nilai type
        if (widget.jenisNilai == JenisNilaiKerja.prosesKerja) {
          await DatabaseHelper.instance.updateNilaiProsesKerja(
            widget.kelasId,
            mahasiswaId,
            validNilai,
          );
        } else {
          await DatabaseHelper.instance.updateNilaiHasilKerja(
            widget.kelasId,
            mahasiswaId,
            validNilai,
          );
        }
      }

      setState(() => _isLoading = false);

      if (mounted) {
        if (hasError) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Beberapa nilai berhasil disimpan, ada yang error'),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Semua nilai berhasil disimpan')),
          );
        }
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  String _konversiAngkaKeABCDE(double nilai) {
    if (nilai >= 80) return 'A';
    if (nilai >= 75) return 'AB';
    if (nilai >= 70) return 'B';
    if (nilai >= 65) return 'BC';
    if (nilai >= 60) return 'C';
    if (nilai >= 55) return 'CD';
    if (nilai >= 40) return 'D';
    return 'E';
  }

  double _konversiABCDEkeAngka(String grade) {
    switch (grade) {
      case 'A': return 85.0;
      case 'AB': return 77.5;
      case 'B': return 72.5;
      case 'BC': return 67.5;
      case 'C': return 62.5;
      case 'CD': return 57.5;
      case 'D': return 47.5;
      case 'E': return 20.0;
      default: return 0.0;
    }
  }

  String? _validateNilai(String? value) {
    if (value == null || value.isEmpty) {
      return null; // Allow empty values
    }

    switch (_skalaPenilaian) {
      case 'ABCDE':
        // Untuk ABCDE, validasi dilakukan di dropdown
        return null;
      case '1-100':
        final nilai = double.tryParse(value);
        if (nilai == null) {
          return 'Nilai harus berupa angka';
        }
        if (nilai < 1 || nilai > 100) {
          return 'Nilai harus antara 1-100';
        }
        break;
      case '1.0-4.0':
        final nilai = double.tryParse(value);
        if (nilai == null) {
          return 'Nilai harus berupa angka';
        }
        if (nilai < 0.0 || nilai > 4.0) {
          return 'Nilai harus antara 0.0-4.0';
        }
        break;
      default:
        final nilai = double.tryParse(value);
        if (nilai == null) {
          return 'Nilai harus berupa angka';
        }
        if (nilai < 0 || nilai > 100) {
          return 'Nilai harus antara 0-100';
        }
        break;
    }
    return null;
  }

  Widget _buildNilaiInput(Map<String, dynamic> data) {
    final mahasiswaId = data['mahasiswa_id'] as int;
    
    if (_skalaPenilaian == 'ABCDE') {
      return DropdownButtonFormField<String>(
        key: _formFieldKeys[mahasiswaId],
        value: _nilaiABCDE[mahasiswaId],
        decoration: const InputDecoration(
          border: OutlineInputBorder(),
          contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        ),
        items: ['A', 'AB', 'B', 'BC', 'C', 'CD', 'D', 'E'].map((String grade) {
          return DropdownMenuItem<String>(
            value: grade,
            child: Text(grade),
          );
        }).toList(),
        onChanged: (String? newValue) {
          setState(() {
            _nilaiABCDE[mahasiswaId] = newValue ?? '';
          });
          if (newValue != null) {
            _saveNilai(mahasiswaId);
          }
        },
      );
    } else {
      return TextFormField(
        key: _formFieldKeys[mahasiswaId],
        controller: _nilaiControllers[mahasiswaId],
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
        ],
        decoration: InputDecoration(
          border: const OutlineInputBorder(),
          hintText: _getHintText(),
          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        ),
        validator: _validateNilai,
        onFieldSubmitted: (_) => _saveNilai(mahasiswaId),
      );
    }
  }

  String _getHintText() {
    switch (_skalaPenilaian) {
      case '1-100':
        return '1-100';
      case '1.0-4.0':
        return '0.0-4.0';
      default:
        return '0-100';
    }
  }

  String get _titleText {
    return widget.jenisNilai == JenisNilaiKerja.prosesKerja 
        ? 'Nilai Proses Kerja' 
        : 'Nilai Hasil Kerja';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_titleText),
            Text(
              widget.namaKelas,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.normal),
            ),
          ],
        ),
        actions: [
          if (!_isLoading)
            TextButton(
              onPressed: _saveAllNilai,
              child: const Text(
                'Simpan Semua',
                style: TextStyle(color: Colors.white),
              ),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _nilaiList.isEmpty
              ? const Center(
                  child: Text('Tidak ada mahasiswa dalam kelas ini'),
                )
              : Column(
                  children: [
                    // Info skala penilaian
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      color: Colors.blue.shade50,
                      child: Text(
                        'Skala Penilaian: $_skalaPenilaian',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _nilaiList.length,
                        itemBuilder: (context, index) {
                          final data = _nilaiList[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                children: [
                                  Expanded(
                                    flex: 3,
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          data['nama'] ?? '',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                          ),
                                        ),
                                        Text(
                                          'NIM: ${data['nim'] ?? ''}',
                                          style: TextStyle(
                                            color: Colors.grey[600],
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: _buildNilaiInput(data),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
      floatingActionButton: _isLoading
          ? null
          : FloatingActionButton.extended(
              onPressed: _saveAllNilai,
              icon: const Icon(Icons.save),
              label: const Text('Simpan Semua'),
              backgroundColor: Colors.green,
            ),
    );
  }
}