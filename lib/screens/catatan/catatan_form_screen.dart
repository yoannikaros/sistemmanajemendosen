import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../helpers/database_helper.dart';

class CatatanFormScreen extends StatefulWidget {
  final Map<String, dynamic>? catatan;

  const CatatanFormScreen({super.key, this.catatan});

  @override
  State<CatatanFormScreen> createState() => _CatatanFormScreenState();
}

class _CatatanFormScreenState extends State<CatatanFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _judulController = TextEditingController();
  final _isiController = TextEditingController();
  
  String _selectedLabel = 'Lainnya';
  DateTime? _selectedDeadline;
  bool _selesai = false;

  final List<String> _labelOptions = ['Pengajaran', 'Penelitian', 'Bimbingan', 'Lainnya'];

  @override
  void initState() {
    super.initState();
    if (widget.catatan != null) {
      _fillForm();
    }
  }

  void _fillForm() {
    final catatan = widget.catatan!;
    _judulController.text = catatan['judul'] ?? '';
    _isiController.text = catatan['isi'] ?? '';
    _selectedLabel = catatan['label'] ?? 'Lainnya';
    _selesai = catatan['selesai'] == 1;
    
    if (catatan['deadline'] != null) {
      _selectedDeadline = DateTime.parse(catatan['deadline']);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.catatan == null ? 'Tambah Catatan' : 'Edit Catatan'),
        actions: [
          TextButton(
            onPressed: _saveCatatan,
            child: const Text('SIMPAN'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _judulController,
              decoration: const InputDecoration(
                labelText: 'Judul Catatan',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Judul catatan harus diisi';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            
            TextFormField(
              controller: _isiController,
              decoration: const InputDecoration(
                labelText: 'Isi Catatan',
                border: OutlineInputBorder(),
                hintText: 'Tulis catatan Anda di sini...',
              ),
              maxLines: 5,
            ),
            const SizedBox(height: 16),
            
            DropdownButtonFormField<String>(
              value: _selectedLabel,
              decoration: const InputDecoration(
                labelText: 'Label',
                border: OutlineInputBorder(),
              ),
              items: _labelOptions.map((label) {
                return DropdownMenuItem<String>(
                  value: label,
                  child: Text(label),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _selectedLabel = value!;
                });
              },
            ),
            const SizedBox(height: 16),
            
            InkWell(
              onTap: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: _selectedDeadline ?? DateTime.now(),
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (date != null) {
                  setState(() {
                    _selectedDeadline = date;
                  });
                }
              },
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Deadline (Opsional)',
                  border: const OutlineInputBorder(),
                  suffixIcon: _selectedDeadline != null
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            setState(() {
                              _selectedDeadline = null;
                            });
                          },
                        )
                      : const Icon(Icons.calendar_today),
                ),
                child: Text(
                  _selectedDeadline != null
                      ? DateFormat('dd MMMM yyyy', 'id_ID').format(_selectedDeadline!)
                      : 'Pilih tanggal deadline',
                  style: TextStyle(
                    color: _selectedDeadline != null ? null : Colors.grey[600],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            
            if (widget.catatan != null)
              CheckboxListTile(
                title: const Text('Selesai'),
                value: _selesai,
                onChanged: (value) {
                  setState(() {
                    _selesai = value ?? false;
                  });
                },
                controlAffinity: ListTileControlAffinity.leading,
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveCatatan() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final db = await DatabaseHelper.instance.database;
    
    final catatanData = {
      'judul': _judulController.text,
      'isi': _isiController.text.isEmpty ? null : _isiController.text,
      'label': _selectedLabel,
      'deadline': _selectedDeadline?.toIso8601String(),
      'selesai': _selesai ? 1 : 0,
    };

    try {
      if (widget.catatan == null) {
        await db.insert('catatan_pribadi', catatanData);
      } else {
        await db.update(
          'catatan_pribadi',
          catatanData,
          where: 'id = ?',
          whereArgs: [widget.catatan!['id']],
        );
      }

      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.catatan == null 
                ? 'Catatan berhasil ditambahkan' 
                : 'Catatan berhasil diperbarui'),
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

  @override
  void dispose() {
    _judulController.dispose();
    _isiController.dispose();
    super.dispose();
  }
}
