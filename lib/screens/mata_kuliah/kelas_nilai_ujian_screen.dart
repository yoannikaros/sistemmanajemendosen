import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../helpers/database_helper.dart';

enum JenisUjian { uts, uas }

class KelasNilaiUjianScreen extends StatefulWidget {
  final int kelasId;
  final String namaKelas;
  final JenisUjian jenisUjian;

  const KelasNilaiUjianScreen({
    super.key,
    required this.kelasId,
    required this.namaKelas,
    required this.jenisUjian,
  });

  @override
  State<KelasNilaiUjianScreen> createState() => _KelasNilaiUjianScreenState();
}

class _KelasNilaiUjianScreenState extends State<KelasNilaiUjianScreen> {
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
        
        // Get the nilai field based on the type of ujian
        final nilaiField = widget.jenisUjian == JenisUjian.uts ? 'uts' : 'uas';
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

      // Choose the right method based on ujian type
      if (widget.jenisUjian == JenisUjian.uts) {
        await DatabaseHelper.instance.updateNilaiUTS(
          widget.kelasId,
          mahasiswaId,
          validNilai,
        );
      } else {
        await DatabaseHelper.instance.updateNilaiUAS(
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
            // Konversi indeks 0.0-4.0 ke skala 0-100
            final nilai = double.tryParse(nilaiStr) ?? 0.0;
            if (nilai < 0.0 || nilai > 4.0) {
              validNilai = 0.0; // Default jika di luar rentang
            } else {
              validNilai = (nilai / 4.0) * 100.0;
            }
            break;
          default:
            final nilai = double.tryParse(nilaiStr) ?? 0.0;
            validNilai = nilai.clamp(0.0, 100.0);
            break;
        }

        try {
          // Choose the right method based on ujian type
          if (widget.jenisUjian == JenisUjian.uts) {
            await DatabaseHelper.instance.updateNilaiUTS(
              widget.kelasId,
              mahasiswaId,
              validNilai,
            );
          } else {
            await DatabaseHelper.instance.updateNilaiUAS(
              widget.kelasId,
              mahasiswaId,
              validNilai,
            );
          }
        } catch (e) {
          hasError = true;
          print('Error menyimpan nilai untuk mahasiswa ID $mahasiswaId: $e');
        }
      }

      // Close loading dialog
      if (mounted) {
        Navigator.pop(context);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              hasError 
                ? 'Beberapa nilai gagal disimpan, silakan cek log'
                : 'Semua nilai berhasil disimpan',
            ),
          ),
        );
      }
    } catch (e) {
      // Close loading dialog
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    String ujianTitle = widget.jenisUjian == JenisUjian.uts ? 'UTS' : 'UAS';
    
    return Scaffold(
      appBar: AppBar(
        title: Text('Nilai $ujianTitle - ${widget.namaKelas}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.save_alt),
            onPressed: _saveAllNilai,
            tooltip: 'Simpan Semua Nilai',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildContent(),
    );
  }

  Widget _buildContent() {
    if (_nilaiList.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.person_off,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'Tidak ada mahasiswa di kelas ini',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _nilaiList.length,
      itemBuilder: (context, index) {
        final data = _nilaiList[index];
        final mahasiswaId = data['mahasiswa_id'] as int;
        final nama = data['nama'] as String;
        final nim = data['nim'] as String;

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Student information
                Text(
                  nama,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  nim,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[700],
                  ),
                ),
                const Divider(),

                // Form for nilai and keterangan
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Input nilai
                    Expanded(
                      flex: 2,
                      child: _skalaPenilaian == 'ABCDE' ?
                        // Dropdown untuk skala ABCDE
                        DropdownButtonFormField<String>(
                          key: _formFieldKeys[mahasiswaId],
                          decoration: InputDecoration(
                            labelText: _getNilaiLabel(),
                            border: const OutlineInputBorder(),
                          ),
                          value: _nilaiABCDE[mahasiswaId] ?? '',
                          items: const [
                            DropdownMenuItem(value: '', child: Text('')),
                            DropdownMenuItem(value: 'A', child: Text('A')),
                            DropdownMenuItem(value: 'AB', child: Text('AB')),
                            DropdownMenuItem(value: 'B', child: Text('B')),
                            DropdownMenuItem(value: 'BC', child: Text('BC')),
                            DropdownMenuItem(value: 'C', child: Text('C')),
                            DropdownMenuItem(value: 'CD', child: Text('CD')),
                            DropdownMenuItem(value: 'D', child: Text('D')),
                            DropdownMenuItem(value: 'E', child: Text('E')),
                          ],
                          onChanged: (value) {
                            setState(() {
                              _nilaiABCDE[mahasiswaId] = value ?? '';
                              // Update nilai controller untuk konsistensi
                              if (value == null || value.isEmpty) {
                                _nilaiControllers[mahasiswaId]?.text = '';
                              } else {
                                // Konversi nilai huruf ke angka
                                double nilaiAngka = _konversiABCDEkeAngka(value);
                                _nilaiControllers[mahasiswaId]?.text = nilaiAngka.toString();
                              }
                            });
                          },
                        ) :
                        // Text field untuk skala lainnya
                        TextFormField(
                          key: _formFieldKeys[mahasiswaId],
                          controller: _nilaiControllers[mahasiswaId],
                          decoration: InputDecoration(
                            labelText: _getNilaiLabel(),
                            border: const OutlineInputBorder(),
                          ),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: _skalaPenilaian == '1.0-4.0' ? [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'^[0-4](\.[0-9])?$'),
                            ),
                          ] : [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'^\d{1,3}(\.\d{0,2})?$'),
                            ),
                          ],
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return null; // Izinkan nilai kosong
                            }
                            try {
                              double nilai = double.parse(value);
                              switch (_skalaPenilaian) {
                                case '1-100':
                                  if (nilai < 1 || nilai > 100) {
                                    return 'Masukkan nilai 1-100';
                                  }
                                  break;
                                case '1.0-4.0':
                                  if (nilai < 0 || nilai > 4) {
                                    return 'Masukkan nilai 0.0-4.0';
                                  }
                                  break;
                              }
                              return null;
                            } catch (e) {
                              return 'Masukkan angka yang valid';
                            }
                          },
                          onFieldSubmitted: (_) => _saveNilai(mahasiswaId),
                        ),  
                    ),
                    const SizedBox(width: 16),

                    // Info skala penilaian
                    Expanded(
                      flex: 3,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: Colors.grey[300]!),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Skala Penilaian:',
                              style: TextStyle(fontSize: 12, color: Colors.grey),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _getSkalaLabel(_skalaPenilaian),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                // Save button
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => _saveNilai(mahasiswaId),
                    icon: const Icon(Icons.save),
                    label: const Text('Simpan'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Mendapatkan label untuk nilai berdasarkan skala
  String _getNilaiLabel() {
    switch (_skalaPenilaian) {
      case 'ABCDE':
        return 'Nilai';
      case '1-100':
        return 'Nilai (1-100)';
      case '1.0-4.0':
        return 'Nilai Indeks (0.0-4.0)';
      default:
        return 'Nilai (0-100)';
    }
  }
  
  // Konversi nilai ABCDE ke angka
  double _konversiABCDEkeAngka(String nilai) {
    switch (nilai) {
      case 'A': return 85.0; // Nilai tengah untuk A (80-100)
      case 'AB': return 77.5; // Nilai tengah untuk AB (75-79.99)
      case 'B': return 72.5; // Nilai tengah untuk B (70-74.99)
      case 'BC': return 67.5; // Nilai tengah untuk BC (65-69.99)
      case 'C': return 62.5; // Nilai tengah untuk C (60-64.99)
      case 'CD': return 57.5; // Nilai tengah untuk CD (55-59.99)
      case 'D': return 47.5; // Nilai tengah untuk D (40-54.99)
      case 'E': return 20.0; // Nilai tengah untuk E (0-39.99)
      default: return 0.0;
    }
  }
  
  // Konversi angka ke ABCDE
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

  // Mendapatkan label deskriptif untuk skala penilaian
  String _getSkalaLabel(String skala) {
    switch (skala) {
      case 'ABCDE':
        return 'Huruf (A, B, C, D, E)';
      case '1-100':
        return 'Angka (1-100)';
      case '1.0-4.0':
        return 'Indeks (1.0-4.0)';
      default:
        return skala;
    }
  }
}
