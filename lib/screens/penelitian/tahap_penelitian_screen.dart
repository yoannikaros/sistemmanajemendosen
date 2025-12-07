import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import '../../helpers/database_helper.dart';
import '../../models/penelitian.dart';
import '../../models/tahap_penelitian.dart';

class TahapPenelitianScreen extends StatefulWidget {
  final Penelitian penelitian;

  const TahapPenelitianScreen({super.key, required this.penelitian});

  @override
  State<TahapPenelitianScreen> createState() => _TahapPenelitianScreenState();
}

class _TahapPenelitianScreenState extends State<TahapPenelitianScreen> {
  List<TahapPenelitian> _tahapList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    // Inisialisasi data lokalisasi untuk format tanggal bahasa Indonesia
    initializeDateFormatting('id_ID', null).then((_) {
      _loadTahapPenelitian();
    });
  }

  Future<void> _loadTahapPenelitian() async {
    setState(() => _isLoading = true);
    
    final db = await DatabaseHelper.instance.database;
    final result = await db.query(
      'progress_penelitian',
      where: 'penelitian_id = ?',
      whereArgs: [widget.penelitian.id],
      orderBy: 'id ASC',
    );

    setState(() {
      _tahapList = result.map((map) => TahapPenelitian.fromMap({
        'id': map['id'],
        'penelitian_id': map['penelitian_id'],
        'tahapan': map['tahapan'],
        'catatan': map['catatan'],
        'tanggal': map['tanggal'],
        'selesai': map['selesai'],
        'created_at': map['created_at'],
      })).toList();
      _isLoading = false;
    });
  }

  Future<void> _showTahapForm({TahapPenelitian? tahap}) async {
    final formKey = GlobalKey<FormState>();
    final tahapanController = TextEditingController(text: tahap?.tahapan ?? '');
    final catatanController = TextEditingController(text: tahap?.catatan ?? '');
    // Pastikan selectedDate tidak pernah null dengan memberikan nilai default DateTime.now()
    DateTime selectedDate = tahap?.tanggal != null ? 
        DateTime.parse(tahap!.tanggal!) : 
        DateTime.now();
    bool isSelesai = tahap?.selesai ?? false;

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tahap == null ? 'Tambah Tahap' : 'Edit Tahap'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: tahapanController,
                  decoration: const InputDecoration(labelText: 'Nama Tahapan'),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Nama tahapan tidak boleh kosong';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: catatanController,
                  decoration: const InputDecoration(labelText: 'Catatan'),
                  maxLines: 3,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Text('Tanggal:'),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextButton(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: selectedDate,
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2100),
                            locale: const Locale('id', 'ID'),
                          );
                          if (picked != null) {
                            // Gunakan variabel lokal untuk dialog, bukan setState
                            selectedDate = picked;
                            // Rebuild dialog dengan nilai baru
                            (context as Element).markNeedsBuild();
                          }
                        },
                        child: Text(
                          DateFormat('dd MMMM yyyy', 'id_ID').format(selectedDate),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Text('Status:'),
                    const SizedBox(width: 8),
                    Switch(
                      value: isSelesai,
                      onChanged: (value) {
                        // Gunakan variabel lokal untuk dialog, bukan setState
                        isSelesai = value;
                        // Rebuild dialog dengan nilai baru
                        (context as Element).markNeedsBuild();
                      },
                    ),
                    Text(isSelesai ? 'Selesai' : 'Belum Selesai'),
                  ],
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                final db = await DatabaseHelper.instance.database;
                
                final tahapData = {
                  'penelitian_id': widget.penelitian.id,
                  'tahapan': tahapanController.text,
                  'catatan': catatanController.text,
                  'tanggal': selectedDate.toIso8601String().split('T')[0],
                  'selesai': isSelesai ? 1 : 0,
                };
                
                if (tahap == null) {
                  // Insert new
                  await db.insert('progress_penelitian', tahapData);
                } else {
                  // Update existing
                  await db.update(
                    'progress_penelitian',
                    tahapData,
                    where: 'id = ?',
                    whereArgs: [tahap.id],
                  );
                }
                
                // Update penelitian progress
                await _updatePenelitianProgress();
                
                if (!context.mounted) return;
                Navigator.pop(context);
                _loadTahapPenelitian();
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Future<void> _updatePenelitianProgress() async {
    final db = await DatabaseHelper.instance.database;
    
    // Count total tahapan and completed tahapan
    final result = await db.rawQuery('''
      SELECT 
        COUNT(*) as total,
        SUM(CASE WHEN selesai = 1 THEN 1 ELSE 0 END) as completed
      FROM progress_penelitian
      WHERE penelitian_id = ?
    ''', [widget.penelitian.id]);
    
    final total = result.first['total'] as int;
    final completed = result.first['completed'] as int;
    
    // Calculate progress percentage
    int progressPercent = 0;
    if (total > 0) {
      progressPercent = ((completed / total) * 100).round();
    }
    
    // Update penelitian progress
    await db.update(
      'penelitian',
      {'progress': progressPercent},
      where: 'id = ?',
      whereArgs: [widget.penelitian.id],
    );
  }

  Future<void> _deleteTahap(TahapPenelitian tahap) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konfirmasi'),
        content: const Text('Apakah Anda yakin ingin menghapus tahap ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    
    if (confirmed == true) {
      final db = await DatabaseHelper.instance.database;
      await db.delete(
        'progress_penelitian',
        where: 'id = ?',
        whereArgs: [tahap.id],
      );
      
      await _updatePenelitianProgress();
      _loadTahapPenelitian();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tahapan Penelitian'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _tahapList.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Belum ada tahapan penelitian',
                        style: TextStyle(fontSize: 16),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () => _showTahapForm(),
                        child: const Text('Tambah Tahap'),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: _tahapList.length,
                  itemBuilder: (context, index) {
                    final tahap = _tahapList[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: ListTile(
                        title: Text(
                          tahap.tahapan,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            decoration: tahap.selesai
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (tahap.tanggal != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  'Tanggal: ${DateFormat('dd MMMM yyyy', 'id_ID').format(DateTime.parse(tahap.tanggal!))}',
                                ),
                              ),
                            if (tahap.catatan != null && tahap.catatan!.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text('Catatan: ${tahap.catatan}'),
                              ),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Checkbox(
                              value: tahap.selesai,
                              onChanged: (value) async {
                                final db = await DatabaseHelper.instance.database;
                                await db.update(
                                  'progress_penelitian',
                                  {'selesai': value! ? 1 : 0},
                                  where: 'id = ?',
                                  whereArgs: [tahap.id],
                                );
                                
                                await _updatePenelitianProgress();
                                _loadTahapPenelitian();
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.edit),
                              onPressed: () => _showTahapForm(tahap: tahap),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete),
                              onPressed: () => _deleteTahap(tahap),
                            ),
                          ],
                        ),
                        isThreeLine: true,
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showTahapForm(),
        child: const Icon(Icons.add),
      ),
    );
  }
}