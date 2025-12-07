import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:file_picker/file_picker.dart';
import 'package:open_file/open_file.dart';
import '../../helpers/database_helper.dart';
import 'kelas_nilai_tugas_screen.dart';

class KelasTugasScreen extends StatefulWidget {
  final int kelasId;
  final String namaKelas;
  final int mataKuliahId;
  final int? selectedPertemuanId;

  const KelasTugasScreen({
    super.key,
    required this.kelasId,
    required this.namaKelas,
    required this.mataKuliahId,
    this.selectedPertemuanId,
  });

  @override
  State<KelasTugasScreen> createState() => _KelasTugasScreenState();
}

class _KelasTugasScreenState extends State<KelasTugasScreen> with SingleTickerProviderStateMixin {
  List<Map<String, dynamic>> _tugasList = [];
  List<Map<String, dynamic>> _pertemuanList = [];
  int? _selectedPertemuanId;
  String? _selectedKategori;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    // Initialize with the passed pertemuanId if available
    if (widget.selectedPertemuanId != null) {
      _selectedPertemuanId = widget.selectedPertemuanId;
    }
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    
    // Load pertemuan list
    final pertemuanData = await DatabaseHelper.instance.getPertemuanByMataKuliah(widget.mataKuliahId);
    
    // Load tugas list
    await _loadTugas();
    
    setState(() {
      _pertemuanList = pertemuanData;
      _isLoading = false;
    });
  }

  Future<void> _loadTugas() async {
    final tugasData = await DatabaseHelper.instance.getTugasByKelas(
      widget.kelasId,
      pertemuanId: _selectedPertemuanId,
      kategori: _selectedKategori,
    );
    
    setState(() {
      _tugasList = tugasData;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Tugas - ${widget.namaKelas}'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh data',
            onPressed: _loadData,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildContent(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showTugasDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Tugas'),
        backgroundColor: Theme.of(context).primaryColor,
      ),
    );
  }

  Widget _buildContent() {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 80),
        child: Column(
          children: [
          // Filter by pertemuan - only show if not pre-selected
          if (widget.selectedPertemuanId == null)
            Card(
              margin: const EdgeInsets.all(16),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Filter Tugas',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int?>(
                      value: _selectedPertemuanId,
                      decoration: const InputDecoration(
                        labelText: 'Filter berdasarkan pertemuan',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('Semua pertemuan'),
                        ),
                        ..._pertemuanList.map((pertemuan) {
                          return DropdownMenuItem<int?>(
                            value: pertemuan['id'] as int,
                            child: Text(
                              'Pertemuan ${pertemuan['pertemuan_ke']} - ${_formatDate(pertemuan['tanggal'])}',
                            ),
                          );
                        }),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _selectedPertemuanId = value;
                        });
                        _loadTugas();
                      },
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String?>(
                      value: _selectedKategori,
                      decoration: const InputDecoration(
                        labelText: 'Filter berdasarkan kategori',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem<String?>(
                          value: null,
                          child: Text('Semua kategori'),
                        ),
                        DropdownMenuItem<String?>(
                          value: 'Tugas Biasa',
                          child: Text('Tugas Biasa'),
                        ),
                        DropdownMenuItem<String?>(
                          value: 'Tugas Besar',
                          child: Text('Tugas Besar'),
                        ),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _selectedKategori = value;
                        });
                        _loadTugas();
                      },
                    ),
                  ],
                ),
              ),
            ),
          // Display selected pertemuan info when pre-selected
          if (widget.selectedPertemuanId != null && _selectedPertemuanId != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                'Tugas untuk ${_getPertemuanInfo(_selectedPertemuanId!)}',
                style: Theme.of(context).textTheme.titleMedium!.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.blue.shade800,
                ),
              ),
            ),
          
          // Tugas list
          _tugasList.isEmpty
              ? _buildEmptyState()
              : _buildTugasList(),
           ],
         ),
       ),
     );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.blue.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.assignment_outlined,
              size: 64,
              color: Theme.of(context).primaryColor,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Belum ada tugas',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _selectedPertemuanId != null
                ? 'Tambahkan tugas untuk pertemuan ini'
                : 'Tambahkan tugas untuk kelas ini',
            style: TextStyle(color: Colors.grey[600], fontSize: 16),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => _showTugasDialog(),
            icon: const Icon(Icons.add),
            label: const Text('Tambah Tugas'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              textStyle: const TextStyle(fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTugasList() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: _tugasList.asMap().entries.map((entry) {
          final index = entry.key;
        final tugas = _tugasList[index];
        final isOverdue = tugas['deadline'] != null && 
            DateTime.parse(tugas['deadline']).isBefore(DateTime.now());
        
        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          clipBehavior: Clip.antiAlias,
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: InkWell(
            onTap: () => _showTugasDialog(tugas: tugas),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header dengan status
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  color: isOverdue ? Colors.red.shade50 : Colors.blue.shade50,
                  child: Row(
                    children: [
                      Icon(
                        isOverdue ? Icons.warning_rounded : Icons.assignment_outlined,
                        color: isOverdue ? Colors.red : Colors.blue.shade700,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        tugas['pertemuan_ke'] != null
                            ? 'Pertemuan ${tugas['pertemuan_ke']}'
                            : 'Umum',
                        style: TextStyle(
                          color: isOverdue ? Colors.red.shade700 : Colors.blue.shade700,
                          fontWeight: FontWeight.w500,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Chip kategori tugas
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: tugas['kategori'] == 'Tugas Besar' 
                              ? Colors.orange.shade100 
                              : Colors.purple.shade100,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: tugas['kategori'] == 'Tugas Besar' 
                                ? Colors.orange.shade300 
                                : Colors.purple.shade300,
                          ),
                        ),
                        child: Text(
                          tugas['kategori'] ?? 'Tugas Biasa',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: tugas['kategori'] == 'Tugas Besar' 
                                ? Colors.orange.shade700 
                                : Colors.purple.shade700,
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (tugas['deadline'] != null)
                        Row(
                          children: [
                            Icon(
                              Icons.schedule,
                              size: 14,
                              color: isOverdue ? Colors.red.shade700 : Colors.blue.shade700,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              DateFormat('dd/MM/yyyy HH:mm').format(DateTime.parse(tugas['deadline'])),
                              style: TextStyle(
                                fontSize: 12,
                                color: isOverdue ? Colors.red.shade700 : Colors.blue.shade700,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
                
                // Konten tugas
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              tugas['judul'],
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          PopupMenuButton(
                            itemBuilder: (context) => [
                              const PopupMenuItem(
                                value: 'nilai',
                                child: Text('Nilai Tugas'),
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
                              if (value == 'nilai') {
                                _navigateToNilaiTugasScreen(tugas);
                              } else if (value == 'edit') {
                                _showTugasDialog(tugas: tugas);
                              } else if (value == 'delete') {
                                _deleteTugas(tugas);
                              }
                            },
                            icon: const Icon(Icons.more_vert),
                          ),
                        ],
                      ),
                      if (tugas['deskripsi'] != null) ...[  
                        const SizedBox(height: 8),
                        Text(
                          tugas['deskripsi'],
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.grey[700],
                            height: 1.3,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      // Tombol dan indikator
                      Row(
                        children: [
                          // Tombol untuk nilai mahasiswa
                          InkWell(
                            onTap: () => _navigateToNilaiTugasScreen(tugas),
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                              decoration: BoxDecoration(
                                color: Colors.green.shade100,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.green.shade300),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.grading,
                                    size: 18,
                                    color: Colors.green.shade700,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Nilai Mahasiswa',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.green.shade700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Tombol file PDF
                          if (tugas['file_pdf'] != null)
                            InkWell(
                              onTap: () => _openPdfFile(tugas['file_pdf']),
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                                decoration: BoxDecoration(
                                  color: Colors.red.shade100,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: Colors.red.shade300),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.picture_as_pdf,
                                      size: 18,
                                      color: Colors.red.shade700,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'PDF',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.red.shade700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
        }).toList(),
      ),
    );
  }

  void _showTugasDialog({Map<String, dynamic>? tugas}) {
    final _formKey = GlobalKey<FormState>();
    final _judulController = TextEditingController(text: tugas?['judul']);
    final _deskripsiController = TextEditingController(text: tugas?['deskripsi']);
    
    int? selectedPertemuanId = tugas?['pertemuan_id'];
    DateTime? selectedDeadline = tugas?['deadline'] != null 
        ? DateTime.parse(tugas!['deadline'])
        : null;
    String? selectedFilePath = tugas?['file_pdf'];
    String? selectedFileName = tugas?['file_pdf']?.split('/').last;
    String selectedKategori = tugas?['kategori'] ?? 'Tugas Biasa';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(tugas == null ? 'Tambah Tugas' : 'Edit Tugas'),
          content: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: _judulController,
                    decoration: const InputDecoration(
                      labelText: 'Judul Tugas',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Judul tugas harus diisi';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  
                  DropdownButtonFormField<int>(
                    value: selectedPertemuanId,
                    decoration: const InputDecoration(
                      labelText: 'Pertemuan (Opsional)',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem<int>(
                        value: null,
                        child: Text('Tidak terkait pertemuan'),
                      ),
                      ..._pertemuanList.map((pertemuan) {
                        return DropdownMenuItem<int>(
                          value: pertemuan['id'] as int,
                          child: Text('Pertemuan ${pertemuan['pertemuan_ke']}'),
                        );
                      }),
                    ],
                    onChanged: (value) {
                      setState(() {
                        selectedPertemuanId = value;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  
                  DropdownButtonFormField<String>(
                    value: selectedKategori,
                    decoration: const InputDecoration(
                      labelText: 'Kategori Tugas',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem<String>(
                        value: 'Tugas Biasa',
                        child: Text('Tugas Biasa'),
                      ),
                      DropdownMenuItem<String>(
                        value: 'Tugas Besar',
                        child: Text('Tugas Besar'),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() {
                        selectedKategori = value!;
                      });
                    },
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Kategori tugas harus dipilih';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  
                  TextFormField(
                    controller: _deskripsiController,
                    decoration: const InputDecoration(
                      labelText: 'Deskripsi',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 16),
                  
                  InkWell(
                    onTap: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: selectedDeadline ?? DateTime.now().add(const Duration(days: 7)),
                        firstDate: DateTime.now(),
                        lastDate: DateTime(2030),
                      );
                      if (date != null) {
                        final time = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay.fromDateTime(selectedDeadline ?? DateTime.now()),
                        );
                        if (time != null) {
                          setState(() {
                            selectedDeadline = DateTime(
                              date.year,
                              date.month,
                              date.day,
                              time.hour,
                              time.minute,
                            );
                          });
                        }
                      }
                    },
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'Deadline (Opsional)',
                        border: const OutlineInputBorder(),
                        suffixIcon: selectedDeadline != null
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  setState(() {
                                    selectedDeadline = null;
                                  });
                                },
                              )
                            : const Icon(Icons.schedule),
                      ),
                      child: Text(
                        selectedDeadline != null
                            ? DateFormat('dd MMMM yyyy, HH:mm', 'id_ID').format(selectedDeadline!)
                            : 'Pilih deadline tugas',
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // File PDF Upload
                  InkWell(
                    onTap: () async {
                      FilePickerResult? result = await FilePicker.platform.pickFiles(
                        type: FileType.custom,
                        allowedExtensions: ['pdf'],
                      );
                      
                      if (result != null) {
                        setState(() {
                          selectedFilePath = result.files.single.path;
                          selectedFileName = result.files.single.name;
                        });
                      }
                    },
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'File PDF (Opsional)',
                        border: const OutlineInputBorder(),
                        suffixIcon: selectedFilePath != null
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  setState(() {
                                    selectedFilePath = null;
                                    selectedFileName = null;
                                  });
                                },
                              )
                            : const Icon(Icons.attach_file),
                      ),
                      child: Text(
                        selectedFileName ?? 'Pilih file PDF',
                        style: TextStyle(
                          color: selectedFileName != null 
                              ? Theme.of(context).textTheme.bodyLarge?.color
                              : Theme.of(context).hintColor,
                        ),
                      ),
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
                if (_formKey.currentState!.validate()) {
                  await _saveTugas(
                    tugas?['id'],
                    _judulController.text,
                    selectedPertemuanId,
                    _deskripsiController.text,
                    selectedDeadline,
                    selectedFilePath,
                    selectedKategori,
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

  Future<void> _openPdfFile(String filePath) async {
    try {
      final result = await OpenFile.open(filePath);
      if (result.type != ResultType.done && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Tidak dapat membuka file: ${result.message}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error membuka file: $e')),
        );
      }
    }
  }

  Future<void> _saveTugas(
    int? id,
    String judul,
    int? pertemuanId,
    String deskripsi,
    DateTime? deadline,
    String? filePdf,
    String kategori,
  ) async {
    final tugasData = {
      'kelas_id': widget.kelasId,
      'pertemuan_id': pertemuanId,
      'judul': judul,
      'deskripsi': deskripsi.isEmpty ? null : deskripsi,
      'deadline': deadline?.toIso8601String(),
      'file_pdf': filePdf,
      'kategori': kategori,
    };

    try {
      if (id == null) {
        await DatabaseHelper.instance.insertTugasKelas(tugasData);
      } else {
        await DatabaseHelper.instance.updateTugasKelas(id, tugasData);
      }
      
      _loadTugas();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(id == null 
                ? 'Tugas berhasil ditambahkan' 
                : 'Tugas berhasil diperbarui'),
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

  Future<void> _deleteTugas(Map<String, dynamic> tugas) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Tugas'),
        content: Text('Apakah Anda yakin ingin menghapus tugas "${tugas['judul']}"?'),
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
        await DatabaseHelper.instance.deleteTugasKelas(tugas['id']);
        _loadTugas();
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Tugas berhasil dihapus')),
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
  
  // Helper to format date
  String _formatDate(String dateStr) {
    final date = DateTime.parse(dateStr);
    return DateFormat('dd/MM/yyyy').format(date);
  }
  
  // Get formatted pertemuan info
  String _getPertemuanInfo(int pertemuanId) {
    final pertemuan = _pertemuanList.firstWhere(
      (p) => p['id'] == pertemuanId, 
      orElse: () => {'pertemuan_ke': '?', 'tanggal': DateTime.now().toString()}
    );
    return 'Pertemuan ${pertemuan['pertemuan_ke']} - ${_formatDate(pertemuan['tanggal'])}';
  }

  // Navigasi ke halaman nilai tugas
  void _navigateToNilaiTugasScreen(Map<String, dynamic> tugas) {
    Navigator.push(
      context, 
      MaterialPageRoute(
        builder: (context) => KelasNilaiTugasScreen(
          kelasId: widget.kelasId,
          tugasId: tugas['id'],
          judulTugas: tugas['judul'],
          namaKelas: widget.namaKelas,
        ),
      ),
    ).then((_) => _loadTugas()); // Reload tugas setelah kembali dari halaman nilai
  }
}
