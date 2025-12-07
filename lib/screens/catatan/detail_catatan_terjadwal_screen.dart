import 'package:flutter/material.dart';
import '../../models/catatan_terjadwal.dart';
import '../../helpers/database_helper.dart';
import 'tambah_catatan_terjadwal_screen.dart';

class DetailCatatanTerjadwalScreen extends StatefulWidget {
  final CatatanTerjadwal catatan;

  const DetailCatatanTerjadwalScreen({Key? key, required this.catatan}) : super(key: key);

  @override
  State<DetailCatatanTerjadwalScreen> createState() => _DetailCatatanTerjadwalScreenState();
}

class _DetailCatatanTerjadwalScreenState extends State<DetailCatatanTerjadwalScreen> {
  final DatabaseHelper _databaseHelper = DatabaseHelper();
  late CatatanTerjadwal _catatan;

  @override
  void initState() {
    super.initState();
    _catatan = widget.catatan;
  }

  Future<void> _toggleSelesai() async {
    await _databaseHelper.toggleSelesaiCatatanTerjadwal(_catatan.id!);
    
    // Refresh data
    final updatedData = await _databaseHelper.getCatatanTerjadwalById(_catatan.id!);
    if (updatedData != null) {
      setState(() {
        _catatan = CatatanTerjadwal.fromMap(updatedData);
      });
    }
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _catatan.isSelesai ? 'Catatan ditandai selesai' : 'Catatan ditandai belum selesai'
        ),
      ),
    );
  }

  Future<void> _deleteCatatan() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konfirmasi'),
        content: const Text('Apakah Anda yakin ingin menghapus catatan ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _databaseHelper.deleteCatatanTerjadwal(_catatan.id!);
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Catatan berhasil dihapus')),
      );
    }
  }

  Color _getKategoriColor(String kategori) {
    switch (kategori.toLowerCase()) {
      case 'belanja':
        return Colors.green;
      case 'anak':
      case 'jadwal anak':
        return Colors.blue;
      case 'acara':
      case 'acara penting':
        return Colors.orange;
      case 'harian':
      case 'to-do harian':
        return Colors.purple;
      case 'pekerjaan':
        return Colors.indigo;
      case 'kesehatan':
        return Colors.red;
      case 'keuangan':
        return Colors.teal;
      default:
        return Colors.grey;
    }
  }

  IconData _getKategoriIcon(String kategori) {
    switch (kategori.toLowerCase()) {
      case 'belanja':
        return Icons.shopping_cart;
      case 'anak':
      case 'jadwal anak':
        return Icons.child_care;
      case 'acara':
      case 'acara penting':
        return Icons.event;
      case 'harian':
      case 'to-do harian':
        return Icons.checklist;
      case 'pekerjaan':
        return Icons.work;
      case 'kesehatan':
        return Icons.health_and_safety;
      case 'keuangan':
        return Icons.attach_money;
      default:
        return Icons.note;
    }
  }

  String _formatDateTime(String? date, String? time) {
    if (date == null && time == null) return '';
    
    String result = '';
    
    if (date != null) {
      final dateTime = DateTime.parse(date);
      final months = [
        '', 'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
        'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
      ];
      result = '${dateTime.day} ${months[dateTime.month]} ${dateTime.year}';
    }
    
    if (time != null) {
      if (result.isNotEmpty) result += ' pukul ';
      result += time;
    }
    
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final kategoriColor = _getKategoriColor(_catatan.kategori);
    final kategoriIcon = _getKategoriIcon(_catatan.kategori);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Catatan'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => TambahCatatanTerjadwalScreen(catatan: _catatan),
                ),
              );
              if (result == true) {
                // Refresh data
                final updatedData = await _databaseHelper.getCatatanTerjadwalById(_catatan.id!);
                if (updatedData != null) {
                  setState(() {
                    _catatan = CatatanTerjadwal.fromMap(updatedData);
                  });
                }
              }
            },
          ),
          PopupMenuButton(
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'toggle',
                child: Row(
                  children: [
                    Icon(
                      _catatan.isSelesai ? Icons.undo : Icons.check,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(_catatan.isSelesai ? 'Tandai Belum Selesai' : 'Tandai Selesai'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete, size: 20, color: Colors.red),
                    SizedBox(width: 8),
                    Text('Hapus', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
            onSelected: (value) {
              if (value == 'toggle') {
                _toggleSelesai();
              } else if (value == 'delete') {
                _deleteCatatan();
              }
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Card
            Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: kategoriColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            kategoriIcon,
                            color: kategoriColor,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _catatan.judul,
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  decoration: _catatan.isSelesai ? TextDecoration.lineThrough : null,
                                  color: _catatan.isSelesai ? Colors.grey : null,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                decoration: BoxDecoration(
                                  color: kategoriColor.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: kategoriColor.withOpacity(0.3)),
                                ),
                                child: Text(
                                  _catatan.kategori,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: kategoriColor,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: _catatan.isSelesai ? Colors.green.withOpacity(0.1) : Colors.orange.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            _catatan.isSelesai ? Icons.check_circle : Icons.pending,
                            color: _catatan.isSelesai ? Colors.green : Colors.orange,
                            size: 24,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            
            // Isi Catatan
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.description, color: Colors.grey.shade600),
                        const SizedBox(width: 8),
                        const Text(
                          'Isi Catatan',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _catatan.isi,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade700,
                        height: 1.5,
                        decoration: _catatan.isSelesai ? TextDecoration.lineThrough : null,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            // Jadwal & Pengingat
            if (_catatan.tanggal != null || _catatan.waktuPengingat != null) ...[
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.schedule, color: Colors.grey.shade600),
                          const SizedBox(width: 8),
                          const Text(
                            'Jadwal & Pengingat',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      
                      if (_catatan.tanggal != null) ...[
                        Row(
                          children: [
                            Icon(Icons.calendar_today, size: 20, color: Colors.blue),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Tanggal',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey,
                                  ),
                                ),
                                Text(
                                  _formatDateTime(_catatan.tanggal, null),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        if (_catatan.waktuPengingat != null) const SizedBox(height: 16),
                      ],
                      
                      if (_catatan.waktuPengingat != null) ...[
                        Row(
                          children: [
                            Icon(Icons.access_time, size: 20, color: Colors.orange),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Waktu Pengingat',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey,
                                  ),
                                ),
                                Text(
                                  _catatan.waktuPengingat!,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                      
                      if (_catatan.tanggal != null && _catatan.waktuPengingat != null) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.blue.shade200),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.event_note, color: Colors.blue.shade600),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _formatDateTime(_catatan.tanggal, _catatan.waktuPengingat),
                                  style: TextStyle(
                                    color: Colors.blue.shade700,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
            
            const SizedBox(height: 16),
            
            // Info Tambahan
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.info_outline, color: Colors.grey.shade600),
                        const SizedBox(width: 8),
                        const Text(
                          'Informasi',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    
                    Row(
                      children: [
                        Icon(Icons.add_circle_outline, size: 16, color: Colors.grey.shade600),
                        const SizedBox(width: 8),
                        const Text('Dibuat: ', style: TextStyle(fontSize: 12, color: Colors.grey)),
                        Text(
                          _formatDateTime(_catatan.createdAt.split('T')[0], _catatan.createdAt.split('T')[1].split('.')[0]),
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                    
                    if (_catatan.updatedAt != null) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.edit_outlined, size: 16, color: Colors.grey.shade600),
                          const SizedBox(width: 8),
                          const Text('Diperbarui: ', style: TextStyle(fontSize: 12, color: Colors.grey)),
                          Text(
                            _formatDateTime(_catatan.updatedAt!.split('T')[0], _catatan.updatedAt!.split('T')[1].split('.')[0]),
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                    
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          _catatan.isSelesai ? Icons.check_circle : Icons.pending,
                          size: 16,
                          color: _catatan.isSelesai ? Colors.green : Colors.orange,
                        ),
                        const SizedBox(width: 8),
                        const Text('Status: ', style: TextStyle(fontSize: 12, color: Colors.grey)),
                        Text(
                          _catatan.isSelesai ? 'Selesai' : 'Belum Selesai',
                          style: TextStyle(
                            fontSize: 12,
                            color: _catatan.isSelesai ? Colors.green : Colors.orange,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _toggleSelesai,
                    icon: Icon(
                      _catatan.isSelesai ? Icons.undo : Icons.check,
                      color: Colors.white,
                    ),
                    label: Text(
                      _catatan.isSelesai ? 'Tandai Belum Selesai' : 'Tandai Selesai',
                      style: const TextStyle(color: Colors.white),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _catatan.isSelesai ? Colors.orange : Colors.green,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  onPressed: _deleteCatatan,
                  icon: const Icon(Icons.delete, color: Colors.white),
                  label: const Text('Hapus', style: TextStyle(color: Colors.white)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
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