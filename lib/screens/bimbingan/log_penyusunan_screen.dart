import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:file_picker/file_picker.dart';
import 'package:open_file/open_file.dart';
import '../../helpers/database_helper.dart';
import '../../models/bimbingan_skripsi.dart';

class LogPenyusunanScreen extends StatefulWidget {
  final int bimbinganId;
  final bool viewOnly;

  const LogPenyusunanScreen({
    super.key,
    required this.bimbinganId,
    this.viewOnly = false,
  });

  @override
  State<LogPenyusunanScreen> createState() => _LogPenyusunanScreenState();
}

class _LogPenyusunanScreenState extends State<LogPenyusunanScreen> {
  List<LogPenyusunanSkripsi> _logs = [];
  bool _isLoading = true;
  final _formKey = GlobalKey<FormState>();
  final _tanggalController = TextEditingController();
  final _babController = TextEditingController();
  final _progressController = TextEditingController();
  final _catatanController = TextEditingController();
  String? _selectedFilePath;
  final List<String> _babList = [
    'BAB I - Pendahuluan',
    'BAB II - Tinjauan Pustaka',
    'BAB III - Metodologi',
    'BAB IV - Hasil dan Pembahasan',
    'BAB V - Kesimpulan',
  ];

  @override
  void initState() {
    super.initState();
    _loadLogs();
    _tanggalController.text = DateFormat('yyyy-MM-dd').format(DateTime.now());
  }

  @override
  void dispose() {
    _tanggalController.dispose();
    _babController.dispose();
    _progressController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  Future<void> _loadLogs() async {
    setState(() => _isLoading = true);
    final logs = await DatabaseHelper.instance.getLogPenyusunanSkripsi(widget.bimbinganId);
    setState(() {
      _logs = logs.map((log) => LogPenyusunanSkripsi.fromMap(log)).toList();
      _isLoading = false;
    });
  }

  Future<void> _pickFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (result != null) {
        setState(() {
          _selectedFilePath = result.files.single.path;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error picking file: $e')),
      );
    }
  }

  Future<void> _openFile(String filePath) async {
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

  Future<void> _submitLog() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      await DatabaseHelper.instance.addLogPenyusunan(
        bimbinganId: widget.bimbinganId,
        tanggal: _tanggalController.text,
        bab: _babController.text,
        progress: int.parse(_progressController.text),
        catatan: _catatanController.text,
        filePath: _selectedFilePath,
      );

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _updateLogStatus(LogPenyusunanSkripsi log, String newStatus) async {
    String? revisi;
    if (newStatus == 'Revisi') {
      revisi = await _showRevisiDialog();
      if (revisi == null) return;
    }

    try {
      await DatabaseHelper.instance.updateLogPenyusunanStatus(
        logId: log.id!,
        status: newStatus,
        revisi: revisi,
      );
      _loadLogs();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<String?> _showRevisiDialog() {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Masukkan Catatan Revisi'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'Catatan revisi...',
            border: OutlineInputBorder(),
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('BATAL'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('SIMPAN'),
          ),
        ],
      ),
    );
  }

  void _showAddLogDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tambah Log Penyusunan'),
        content: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _tanggalController,
                  decoration: const InputDecoration(labelText: 'Tanggal'),
                  readOnly: true,
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime(2000),
                      lastDate: DateTime.now(),
                    );
                    if (date != null) {
                      _tanggalController.text = DateFormat('yyyy-MM-dd').format(date);
                    }
                  },
                  validator: (value) => value?.isEmpty == true ? 'Wajib diisi' : null,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(labelText: 'Bab'),
                  items: _babList.map((bab) {
                    return DropdownMenuItem(
                      value: bab,
                      child: Text(bab),
                    );
                  }).toList(),
                  onChanged: (value) {
                    _babController.text = value ?? '';
                  },
                  validator: (value) => value == null ? 'Wajib dipilih' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _progressController,
                  decoration: const InputDecoration(
                    labelText: 'Progress (%)',
                    suffixText: '%',
                  ),
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value?.isEmpty == true) return 'Wajib diisi';
                    final progress = int.tryParse(value!);
                    if (progress == null) return 'Harus berupa angka';
                    if (progress < 0 || progress > 100) return 'Nilai harus 0-100';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _catatanController,
                  decoration: const InputDecoration(labelText: 'Catatan'),
                  maxLines: 3,
                  validator: (value) => value?.isEmpty == true ? 'Wajib diisi' : null,
                ),
                const SizedBox(height: 16),
                ListTile(
                  title: Text(_selectedFilePath ?? 'Pilih file PDF'),
                  trailing: const Icon(Icons.attach_file),
                  onTap: _pickFile,
                  shape: RoundedRectangleBorder(
                    side: BorderSide(color: Colors.grey[300]!),
                    borderRadius: BorderRadius.circular(4),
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
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _submitLog();
            },
            child: const Text('SIMPAN'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Log Penyusunan Skripsi'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadLogs,
              child: _logs.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.note_alt_outlined, size: 64, color: Colors.grey[400]),
                          const SizedBox(height: 16),
                          Text(
                            'Belum ada log penyusunan',
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _logs.length,
                      itemBuilder: (context, index) {
                        final log = _logs[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ListTile(
                                title: Text(
                                  log.bab,
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                                subtitle: Text(
                                  DateFormat('dd MMM yyyy').format(DateTime.parse(log.tanggal)),
                                ),
                                trailing: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: _getStatusColor(log.status),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    log.status,
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: LinearProgressIndicator(
                                        value: log.progress / 100,
                                        backgroundColor: Colors.grey[200],
                                        minHeight: 8,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text('Progress: ${log.progress}%'),
                                    const SizedBox(height: 8),
                                    Text(log.catatan),
                                    if (log.revisi != null) ...[
                                      const SizedBox(height: 8),
                                      Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: Colors.red[50],
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Catatan Revisi:',
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: Colors.red,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(log.revisi!),
                                          ],
                                        ),
                                      ),
                                    ],
                                    if (log.filePath != null)
                                      TextButton.icon(
                                        icon: const Icon(Icons.file_present),
                                        label: const Text('Lihat File'),
                                        onPressed: () => _openFile(log.filePath!),
                                      ),
                                  ],
                                ),
                              ),
                              if (!widget.viewOnly && log.status == 'Pending')
                                Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      TextButton(
                                        onPressed: () => _updateLogStatus(log, 'Revisi'),
                                        child: const Text('REVISI'),
                                      ),
                                      const SizedBox(width: 8),
                                      ElevatedButton(
                                        onPressed: () => _updateLogStatus(log, 'Disetujui'),
                                        child: const Text('SETUJUI'),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
      floatingActionButton: !widget.viewOnly
          ? FloatingActionButton.extended(
              onPressed: _showAddLogDialog,
              icon: const Icon(Icons.add),
              label: const Text('Tambah Log'),
            )
          : null,
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Disetujui':
        return Colors.green;
      case 'Revisi':
        return Colors.orange;
      case 'Pending':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }
}
