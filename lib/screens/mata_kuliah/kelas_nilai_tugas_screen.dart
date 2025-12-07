import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../helpers/database_helper.dart';

class KelasNilaiTugasScreen extends StatefulWidget {
  final int kelasId;
  final int tugasId;
  final String judulTugas;
  final String namaKelas;

  const KelasNilaiTugasScreen({
    super.key,
    required this.kelasId,
    required this.tugasId,
    required this.judulTugas,
    required this.namaKelas,
  });

  @override
  State<KelasNilaiTugasScreen> createState() => _KelasNilaiTugasScreenState();
}

class _KelasNilaiTugasScreenState extends State<KelasNilaiTugasScreen> {
  List<Map<String, dynamic>> _nilaiTugasList = [];
  bool _isLoading = true;
  final Map<int, TextEditingController> _nilaiControllers = {};
  final Map<int, GlobalKey<FormFieldState>> _formFieldKeys = {};
  final Map<int, bool> _savingStates = {};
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
    // Bersihkan controllers untuk mencegah memory leak
    _nilaiControllers.values.forEach((controller) => controller.dispose());
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      // Ambil informasi skala penilaian
      final bobotData = await DatabaseHelper.instance.getBobotPenilaianByKelas(widget.kelasId);
      if (bobotData != null) {
        setState(() {
          _skalaPenilaian = bobotData['skala_penilaian'] as String? ?? 'ABCDE';
        });
      }

      final nilaiData = await DatabaseHelper.instance.getNilaiTugasByKelasAndTugas(
        widget.kelasId,
        widget.tugasId,
      );

      setState(() {
        _nilaiTugasList = nilaiData;
        _isLoading = false;
      });

      // Inisialisasi controllers untuk setiap mahasiswa
      for (var data in _nilaiTugasList) {
        // Gunakan null-safety untuk mencegah TypeError
        final mahasiswaId = data['mahasiswa_id'] != null ? (data['mahasiswa_id'] as int) : 0;
        final nilai = data['nilai'] != null ? (data['nilai'] as num).toDouble() : null;

        _nilaiControllers[mahasiswaId] = TextEditingController(
          text: nilai?.toString() ?? '',
        );
        
        // Jika skala ABCDE, konversi nilai angka ke huruf
        if (_skalaPenilaian == 'ABCDE' && nilai != null) {
          _nilaiABCDE[mahasiswaId] = _konversiAngkaKeABCDE(nilai);
        }
        
        _formFieldKeys[mahasiswaId] = GlobalKey<FormFieldState>();
        _savingStates[mahasiswaId] = false; // Inisialisasi loading state untuk setiap mahasiswa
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

  Future<void> _saveNilaiTugas(int mahasiswaId) async {
    // Tampilkan loading state
    setState(() {
      _savingStates[mahasiswaId] = true;
    });
  
    try {
      // Debug print untuk memeriksa nilai yang dimasukkan
      print('Mencoba menyimpan nilai untuk mahasiswa ID: $mahasiswaId');
      print('Kelas ID: ${widget.kelasId}, Tugas ID: ${widget.tugasId}');
      
      // Validasi input
      if (_formFieldKeys[mahasiswaId]?.currentState?.validate() != true) {
        print('Validasi gagal untuk mahasiswa ID: $mahasiswaId');
        setState(() {
          _savingStates[mahasiswaId] = false;
        });
        return;
      }

      final nilaiStr = _nilaiControllers[mahasiswaId]?.text ?? '';
      print('Nilai string: "$nilaiStr"');
      
      if (nilaiStr.isEmpty) {
        print('Nilai kosong, tidak disimpan');
        setState(() {
          _savingStates[mahasiswaId] = false;
        });
        return; // Jika nilai kosong, tidak perlu disimpan
      }

      // Konversi nilai berdasarkan skala penilaian
      double validNilai;
      
      switch (_skalaPenilaian) {
        case 'ABCDE':
          validNilai = _konversiABCDEkeAngka(_nilaiABCDE[mahasiswaId] ?? '');
          print('Skala ABCDE: nilai $validNilai');
          break;
        case '1-100':
          validNilai = double.tryParse(nilaiStr.replaceAll(',', '.')) ?? 0.0;
          print('Skala 1-100: nilai $validNilai');
          break;
        case '1.0-4.0':
          // Konversi indeks 0.0-4.0 ke skala 0-100
          if (double.tryParse(nilaiStr.replaceAll(',', '.')) == null) {
            setState(() {
              _savingStates[mahasiswaId] = false;
            });
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Nilai indeks harus antara 0.0-4.0'),
                duration: Duration(seconds: 2),
              ),
            );
            return;
          }
          validNilai = (double.parse(nilaiStr.replaceAll(',', '.')) / 4.0) * 100.0;
          print('Skala 1.0-4.0: nilai $validNilai');
          break;
        default:
          validNilai = double.tryParse(nilaiStr.replaceAll(',', '.')) ?? 0.0;
          print('Skala default: nilai $validNilai');
          break;
      }

      // Simpan ke database
      print('Menyimpan ke database...');
      try {
        await DatabaseHelper.instance.updateNilaiTugas(
          widget.kelasId,
          widget.tugasId,
          mahasiswaId,
          validNilai,
        );
        print('Berhasil disimpan ke database!');

        // Verifikasi apakah data benar-benar tersimpan
        final checkData = await DatabaseHelper.instance.queryNilaiTugas(
          widget.kelasId,
          widget.tugasId,
          mahasiswaId,
        );
        
        if (checkData.isNotEmpty) {
          print('Verifikasi data: ${checkData.first}');
        } else {
          print('PERINGATAN: Data tidak ditemukan setelah penyimpanan!');
        }
      } catch (dbError) {
        print('Error database saat menyimpan: $dbError');
        rethrow;
      }

      // Reload data dengan delay kecil untuk memastikan database sudah terperbarui
      await Future.delayed(const Duration(milliseconds: 200));
      await _loadData();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Nilai berhasil disimpan'), 
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      print('Error saat menyimpan: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      // Reset loading state
      if (mounted) {
        setState(() {
          _savingStates[mahasiswaId] = false;
        });
      }
    }
  }

  Future<void> _saveAllNilai() async {
    bool hasError = false;

    // Validasi semua field terlebih dahulu
    bool allValid = true;
    _formFieldKeys.forEach((_, key) {
      if (key.currentState?.validate() != true) {
        allValid = false;
      }
    });

    if (!allValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ada kesalahan pada input nilai')),
      );
      return;
    }

    // Tampilkan loading indicator
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Menyimpan nilai...')
          ],
        ),
      ),
    );

    try {
      // Simpan semua nilai
      for (var data in _nilaiTugasList) {
        // Gunakan null-safety untuk mencegah TypeError
        final mahasiswaId = data['mahasiswa_id'] != null ? (data['mahasiswa_id'] as int?) : null;
        if (mahasiswaId == null) continue;

        final nilaiStr = _nilaiControllers[mahasiswaId]?.text ?? '';
        
        if (nilaiStr.isEmpty) {
          continue; // Skip jika nilai kosong
        }
        
        // Konversi nilai berdasarkan skala penilaian
        double validNilai;
        double nilai = double.tryParse(nilaiStr) ?? 0.0;
        
        switch (_skalaPenilaian) {
          case 'ABCDE':
            validNilai = _konversiABCDEkeAngka(_nilaiABCDE[mahasiswaId] ?? '');
            break;
          case '1-100':
            validNilai = nilai.clamp(1.0, 100.0);
            break;
          case '1.0-4.0':
            // Konversi indeks 0.0-4.0 ke skala 0-100
            if (nilai < 0.0 || nilai > 4.0) {
              validNilai = 0.0; // Default jika di luar rentang
            } else {
              validNilai = (nilai / 4.0) * 100.0;
            }
            break;
          default:
            validNilai = nilai.clamp(0.0, 100.0);
            break;
        }

        try {
          await DatabaseHelper.instance.updateNilaiTugas(
            widget.kelasId,
            widget.tugasId,
            mahasiswaId,
            validNilai,
          );
        } catch (e) {
          hasError = true;
          print('Error saving nilai for mahasiswa ID $mahasiswaId: $e');
        }
      }

      // Reload data
      await _loadData();
    } catch (e) {
      hasError = true;
      print('Error in _saveAllNilai: $e');
    } finally {
      // Tutup dialog loading
      if (mounted) Navigator.of(context).pop();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              hasError
                  ? 'Beberapa nilai gagal disimpan'
                  : 'Semua nilai berhasil disimpan',
            ),
          ),
        );
      }
    }
  }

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

  String _getSkalaLabel(String skalaPenilaian) {
    switch (skalaPenilaian) {
      case 'ABCDE':
        return 'A, AB, B, BC, C, CD, D, E';
      case 'ABCD':
        return 'A, AB, B, BC, C, CD, D, E';
      default:
        return 'Skala penilaian tidak diketahui';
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Nilai Tugas - ${widget.judulTugas}'),
        actions: [
          if (!_isLoading && _nilaiTugasList.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.save),
              tooltip: 'Simpan Semua Nilai',
              onPressed: _saveAllNilai,
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildContent(),
    );
  }

  Widget _buildContent() {
    if (_nilaiTugasList.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.people_outline,
              size: 80,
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
      itemCount: _nilaiTugasList.length,
      itemBuilder: (context, index) {
        final data = _nilaiTugasList[index];
        // Gunakan null-safety untuk mencegah TypeError pada nilai null
        final mahasiswaId = data['mahasiswa_id'] != null ? (data['mahasiswa_id'] as int) : 0;
        final nama = data['nama_mahasiswa'] as String? ?? '';
        final nim = data['nim'] as String? ?? '';

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Informasi mahasiswa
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

                // Form input nilai dan keterangan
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
                          onFieldSubmitted: (_) => _saveNilaiTugas(mahasiswaId),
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

                // Tombol simpan dengan UI modern
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton(
                    onPressed: _savingStates[mahasiswaId] == true ? null : () => _saveNilaiTugas(mahasiswaId),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).primaryColor,
                      foregroundColor: Colors.white,
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    child: _savingStates[mahasiswaId] == true
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Text('Menyimpan...'),
                            ],
                          )
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.save),
                              const SizedBox(width: 8),
                              const Text('Simpan'),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
