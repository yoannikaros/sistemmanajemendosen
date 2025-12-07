import 'package:flutter/material.dart';
import '../../helpers/database_helper.dart';
import '../../models/penelitian.dart';

class PenelitianFormScreen extends StatefulWidget {
  final Penelitian? penelitian;

  const PenelitianFormScreen({super.key, this.penelitian});

  @override
  State<PenelitianFormScreen> createState() => _PenelitianFormScreenState();
}

class _PenelitianFormScreenState extends State<PenelitianFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _judulController = TextEditingController();
  final _deskripsiController = TextEditingController();
  final _targetController = TextEditingController();
  
  int _progress = 0;
  String _selectedStatus = 'Aktif';

  final List<String> _statusList = ['Aktif', 'Selesai', 'Ditunda'];

  @override
  void initState() {
    super.initState();
    if (widget.penelitian != null) {
      _fillForm();
    }
  }

  void _fillForm() {
    final penelitian = widget.penelitian!;
    _judulController.text = penelitian.judul;
    _deskripsiController.text = penelitian.deskripsi ?? '';
    _targetController.text = penelitian.target ?? '';
    _progress = penelitian.progress;
    _selectedStatus = penelitian.status;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.penelitian == null ? 'Tambah Penelitian' : 'Edit Penelitian'),
        actions: [
          TextButton(
            onPressed: _savePenelitian,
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
                labelText: 'Judul Penelitian',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Judul penelitian harus diisi';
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
                hintText: 'Jelaskan latar belakang penelitian...',
              ),
              maxLines: 4,
            ),
            const SizedBox(height: 16),
            
            TextFormField(
              controller: _targetController,
              decoration: const InputDecoration(
                labelText: 'Target/Tujuan',
                border: OutlineInputBorder(),
                hintText: 'Publikasi jurnal, seminar, dll...',
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 16),
            
            Text(
              'Progress: $_progress%',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Slider(
              value: _progress.toDouble(),
              min: 0,
              max: 100,
              divisions: 20,
              label: '$_progress%',
              onChanged: (value) {
                setState(() {
                  _progress = value.round();
                });
              },
            ),
            const SizedBox(height: 16),
            
            DropdownButtonFormField<String>(
              value: _selectedStatus,
              decoration: const InputDecoration(
                labelText: 'Status',
                border: OutlineInputBorder(),
              ),
              items: _statusList.map((status) {
                return DropdownMenuItem<String>(
                  value: status,
                  child: Text(status),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _selectedStatus = value!;
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _savePenelitian() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final db = await DatabaseHelper.instance.database;
    
    final penelitian = Penelitian(
      id: widget.penelitian?.id,
      judul: _judulController.text,
      deskripsi: _deskripsiController.text.isEmpty ? null : _deskripsiController.text,
      target: _targetController.text.isEmpty ? null : _targetController.text,
      progress: _progress,
      status: _selectedStatus,
    );

    try {
      if (widget.penelitian == null) {
        await db.insert('penelitian', penelitian.toMap());
      } else {
        await db.update(
          'penelitian',
          penelitian.toMap(),
          where: 'id = ?',
          whereArgs: [widget.penelitian!.id],
        );
      }

      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.penelitian == null 
                ? 'Penelitian berhasil ditambahkan' 
                : 'Penelitian berhasil diperbarui'),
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
    _deskripsiController.dispose();
    _targetController.dispose();
    super.dispose();
  }
}
