import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../helpers/database_helper.dart';
import '../../helpers/pdf_helper.dart';
import '../../models/bimbingan_skripsi.dart';
import '../../models/revisi.dart';
import 'bimbingan_form_screen.dart';
import 'log_bimbingan_screen.dart';
import 'log_penyusunan_screen.dart';
import 'penilaian_penguji_screen.dart';
import 'kriteria_penilaian_screen.dart';

class BimbinganDetailScreen extends StatefulWidget {
  final int bimbinganId;

  const BimbinganDetailScreen({super.key, required this.bimbinganId});

  @override
  State<BimbinganDetailScreen> createState() => _BimbinganDetailScreenState();
}

class _BimbinganDetailScreenState extends State<BimbinganDetailScreen> {
  BimbinganSkripsi? _bimbingan;
  List<LogBimbingan> _logBimbingan = [];
  List<Revisi> _revisiList = [];
  bool _isLoading = true;
  String? _error;
  List<String> get _tahapanList {
    if (_bimbingan?.kategori == 'Penguji') {
      return ['Seminar', 'Sidang'];
    }
    return ['Proposal', 'Seminar', 'Penyusunan', 'Sidang'];
  }

  @override
  void initState() {
    super.initState();
    _loadBimbinganDetail();
  }

  Future<void> _loadBimbinganDetail() async {
    setState(() => _isLoading = true);
    
    final db = await DatabaseHelper.instance.database;
    
    final bimbinganResult = await db.rawQuery(
      '''
      SELECT bs.*, m.nama as nama_mahasiswa, m.nim, p.nama as prodi_nama, a.tahun as angkatan_tahun
      FROM bimbingan_skripsi bs
      JOIN mahasiswa m ON bs.mahasiswa_id = m.id
      LEFT JOIN prodi p ON m.prodi_id = p.id
      LEFT JOIN angkatan a ON m.angkatan_id = a.id
      WHERE bs.id = ?
    ''',
      [widget.bimbinganId],
    );

    final logResult = await DatabaseHelper.instance.getLogBimbinganWithDocs(
      widget.bimbinganId,
    );

    if (bimbinganResult.isNotEmpty) {
      setState(() {
        _bimbingan = BimbinganSkripsi.fromMap(bimbinganResult.first);
        _logBimbingan =
            logResult.map((map) => LogBimbingan.fromMap(map)).toList();
        _isLoading = false;
      });
      await _loadRevisiData();
    }
  }

  Future<void> _loadRevisiData() async {
    try {
      final revisiData = await DatabaseHelper.instance.getRevisiByBimbingan(widget.bimbinganId);
      final revisiList = revisiData.map((data) => Revisi.fromMap(data)).toList();
      setState(() {
        _revisiList = revisiList;
      });
    } catch (e) {
      print('Error loading revisi data: $e');
    }
  }

  Future<void> _updateTahapan(String newTahapan) async {
    try {
      final db = await DatabaseHelper.instance.database;
      await db.update(
        'bimbingan_skripsi',
        {'tahapan': newTahapan},
        where: 'id = ?',
        whereArgs: [widget.bimbinganId],
      );
      _loadBimbinganDetail();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Tahapan berhasil diperbarui ke $newTahapan')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _updateKategori(String newKategori) async {
    try {
      final db = await DatabaseHelper.instance.database;
      await db.update(
        'bimbingan_skripsi',
        {'kategori': newKategori},
        where: 'id = ?',
        whereArgs: [widget.bimbinganId],
      );
      _loadBimbinganDetail();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Kategori berhasil diperbarui ke $newKategori')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _bimbingan == null
              ? const Center(child: Text('Bimbingan tidak ditemukan'))
              : NestedScrollView(
                headerSliverBuilder:
                    (context, innerBoxIsScrolled) => [
                      SliverAppBar(
                        expandedHeight: 200,
                        floating: false,
                        pinned: true,
                        flexibleSpace: FlexibleSpaceBar(
                          title: Text(
                            _bimbingan?.namaMahasiswa ?? 'Detail Bimbingan',
                            style: const TextStyle(color: Colors.white),
                          ),
                          background: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Theme.of(context).primaryColor,
                                  Theme.of(
                                    context,
                                  ).primaryColor.withOpacity(0.8),
                                ],
                              ),
                            ),
                            child: SafeArea(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    // Hide progress circle for Penyusunan and Sidang stages
                                    if (_bimbingan!.tahapan != 'Penyusunan' && _bimbingan!.tahapan != 'Sidang')
                                      CircleAvatar(
                                        radius: 40,
                                        backgroundColor: _getProgressColor(
                                          _bimbingan!.progressRatio,
                                        ),
                                        child: Text(
                                          '${(_bimbingan!.progressRatio * 100).round()}%',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
        actions: [
          PopupMenuButton(
            icon: const Icon(Icons.more_vert, color: Colors.white),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'edit',
                child: const Row(
                  children: [
                    Icon(Icons.edit, size: 20),
                    SizedBox(width: 8),
                    Text('Edit Bimbingan'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'kriteria',
                child: const Row(
                  children: [
                    Icon(Icons.assessment, size: 20),
                    SizedBox(width: 8),
                    Text('Kelola Kriteria'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'laporan_pdf',
                child: const Row(
                  children: [
                    Icon(Icons.picture_as_pdf, size: 20),
                    SizedBox(width: 8),
                    Text('Buat Laporan PDF'),
                  ],
                ),
              ),
            ],
            onSelected: (value) async {
              if (value == 'edit') {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => BimbinganFormScreen(
                      bimbingan: _bimbingan,
                    ),
                  ),
                );
                if (result == true) {
                  _loadBimbinganDetail();
                }
              } else if (value == 'kriteria') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const KriteriaPenilaianScreen(),
                  ),
                );
              } else if (value == 'laporan_pdf') {
                _generateLaporanPdf();
              }
            },
          ),
        ],
      ),
                    ],
                body: _buildContent(),
              ),
      //floatingActionButton: _buildFloatingActionButton(),
    );
  }

  Widget _buildContent() {
    return RefreshIndicator(
      onRefresh: _loadBimbinganDetail,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              child: Card(
                elevation: 1,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
                      Text(
                        'Judul Skripsi',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _bimbingan!.judulSkripsi,
                        style: const TextStyle(fontSize: 16, height: 1.5),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                          'Status Bimbingan',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                        decoration: BoxDecoration(
                          color: _getStatusColor(_bimbingan!.status),
                            borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _bimbingan!.status,
                          style: const TextStyle(
                            color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Kategori Bimbingan',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey[300]!),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _bimbingan!.kategori,
                          items: ['Bimbingan', 'Penguji'].map((kategori) {
                            return DropdownMenuItem(
                              value: kategori,
                              child: Text(kategori),
                            );
                          }).toList(),
                          onChanged: (newKategori) {
                            if (newKategori != null && newKategori != _bimbingan!.kategori) {
                              _updateKategori(newKategori);
                            }
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Tahapan Skripsi',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children:
                          _tahapanList.map((tahapan) {
                            final isActive = _bimbingan!.tahapan == tahapan;
                            final canSelect =
                                _tahapanList.indexOf(tahapan) <=
                                _tahapanList.indexOf(_bimbingan!.tahapan) + 1;

                            return Expanded(
                              child: GestureDetector(
                                onTap:
                                    canSelect
                                        ? () =>
                                            _showUpdateTahapanDialog(tahapan)
                                        : null,
                                child: Container(
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color:
                                        isActive
                                            ? Colors.blue
                                            : Colors.grey[200],
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color:
                                          isActive
                                              ? Colors.blue
                                              : Colors.grey[300]!,
                                    ),
                                  ),
                                  child: Text(
                                    tahapan,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color:
                                          isActive
                                              ? Colors.white
                                              : Colors.grey[600],
                                      fontWeight:
                                          isActive
                                              ? FontWeight.bold
                                              : FontWeight.normal,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Informasi Mahasiswa',
                      style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  _buildInfoRow('NIM', _bimbingan!.nim ?? '-'),
                  _buildInfoRow('Prodi', _bimbingan!.prodiNama ?? '-'),
                    _buildInfoRow(
                      'Angkatan',
                      _bimbingan!.angkatanTahun?.toString() ?? '-',
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          
          // Hide progress for Penyusunan and Sidang stages, and for Penguji category
          if (_bimbingan!.tahapan != 'Penyusunan' && _bimbingan!.tahapan != 'Sidang' && _bimbingan!.kategori != 'Penguji')
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Progress Bimbingan',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: _bimbingan!.progressRatio,
                        backgroundColor: Colors.grey[200],
                        color: _getProgressColor(_bimbingan!.progressRatio),
                        minHeight: 10,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _bimbingan!.progressText,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        if (_bimbingan!.lastBimbinganDate != null)
                          Text(
                            'Terakhir: ${DateFormat('dd MMM yyyy').format(DateTime.parse(_bimbingan!.lastBimbinganDate!))}',
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                      ],
                    ),
                  ],
              ),
            ),
          ),

          const SizedBox(height: 16),
          
          // Hide log bimbingan for Penyusunan stage and Penguji category
          if (_bimbingan!.tahapan != 'Penyusunan' && _bimbingan!.kategori != 'Penguji')
            Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Log Bimbingan',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                          TextButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                  builder:
                                      (context) => LogBimbinganScreen(
                                bimbinganId: widget.bimbinganId,
                                viewOnly: true,
                              ),
                            ),
                          );
                        },
                            icon: const Icon(Icons.history),
                            label: const Text('Lihat Semua'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (_logBimbingan.isEmpty)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.note_alt_outlined,
                                  size: 48,
                                  color: Colors.grey[400],
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Belum ada log bimbingan',
                                  style: TextStyle(color: Colors.grey[600]),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        ..._logBimbingan
                            .take(3)
                            .map((log) => _buildLogItem(log)),
                    ],
                  ),
                ),
              ),
            // Hide Penyusunan Skripsi section for Penguji category
            if (_bimbingan!.tahapan == 'Penyusunan' && _bimbingan!.kategori != 'Penguji')
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Penyusunan Skripsi',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          TextButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder:
                                      (context) => LogPenyusunanScreen(
                                        bimbinganId: widget.bimbinganId,
                                      ),
                                ),
                              ).then((value) {
                                if (value == true) {
                                  _loadBimbinganDetail();
                                }
                              });
                            },
                            icon: const Icon(Icons.edit_document),
                            label: const Text('Kelola'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                      const Text(
                        'Status Penyusunan per Bab:',
                        style: TextStyle(fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 8),
                      FutureBuilder<double>(
                        future: DatabaseHelper.instance.getSkripsiProgress(
                          widget.bimbinganId,
                        ),
                        builder: (context, snapshot) {
                          final progress = snapshot.data ?? 0.0;
                          return Column(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: LinearProgressIndicator(
                                  value: progress / 100,
                                  backgroundColor: Colors.grey[200],
                                  color: _getProgressColor(progress / 100),
                                  minHeight: 10,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Total Progress: ${progress.round()}%',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                ],
                ),
              ),
            ),
          
          // Penilaian section for Penguji category
          if (_bimbingan!.kategori == 'Penguji') ...[
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Penilaian Penguji',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        TextButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => PenilaianPengujiScreen(
                                  bimbinganId: widget.bimbinganId,
                                  judulSkripsi: _bimbingan!.judulSkripsi,
                                  namaMahasiswa: _bimbingan!.namaMahasiswa ?? '',
                                  tahapan: _bimbingan!.tahapan,
                                ),
                              ),
                            ).then((value) {
                              if (value == true) {
                                _loadBimbinganDetail();
                              }
                            });
                          },
                          icon: const Icon(Icons.assessment),
                          label: const Text('Kelola'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Tahapan Skripsi untuk Penguji
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.blue.withOpacity(0.3)),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.school,
                            color: Colors.blue[700],
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Tahapan: ',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.blue,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _bimbingan!.tahapan,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    FutureBuilder<Map<String, dynamic>>(
                      future: DatabaseHelper.instance.calculateFinalScore(widget.bimbinganId, tahapan: _bimbingan!.tahapan),
                      builder: (context, snapshot) {
                        if (snapshot.hasData && snapshot.data!['jumlah_kriteria'] > 0) {
                          final finalScore = snapshot.data!;
                          return Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Nilai Akhir (${_bimbingan!.tahapan})',
                                        style: TextStyle(
                                          color: Colors.grey[600],
                                          fontSize: 14,
                                        ),
                                      ),
                                      Text(
                                        '${finalScore['nilai_akhir'].toStringAsFixed(2)}',
                                        style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _getGradeColor(finalScore['grade']),
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Text(
                                      finalScore['grade'],
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _getGradeDescription(finalScore['grade']),
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          );
                        } else {
                          return Text(
                            'Belum ada penilaian untuk tahapan ${_bimbingan!.tahapan}',
                            style: const TextStyle(color: Colors.grey),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
            
            // Card Revisi untuk kategori Penguji
            const SizedBox(height: 16),
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.edit_note,
                          color: Colors.orange[700],
                          size: 24,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Revisi Skripsi',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.orange[700],
                          ),
                        ),
                        const Spacer(),
                        ElevatedButton.icon(
                          onPressed: () => _showAddRevisiDialog(),
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('Tambah'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orange[700],
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (_revisiList.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey[300]!),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.assignment_outlined,
                              size: 48,
                              color: Colors.grey[400],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Belum ada revisi untuk ${_bimbingan!.tahapan}',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _revisiList.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final revisi = _revisiList[index];
                          return _buildRevisiItem(revisi);
                        },
                      ),
                  ],
                ),
              ),
            ),
            
            // Card Tanggal Seminar/Sidang
            const SizedBox(height: 16),
            if (_shouldShowTanggalCard())
              Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            _getTanggalIcon(),
                            color: _getTanggalColor(),
                            size: 24,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _getTanggalTitle(),
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: _getTanggalColor(),
                            ),
                          ),
                          const Spacer(),
                          ElevatedButton.icon(
                            onPressed: () => _showEditTanggalDialog(),
                            icon: const Icon(Icons.edit, size: 16),
                            label: const Text('Edit'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _getTanggalColor(),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: _getTanggalColor().withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: _getTanggalColor().withOpacity(0.3)),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.calendar_today,
                              color: _getTanggalColor(),
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _getTanggalTitle(),
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.grey[600],
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _getTanggalValue() ?? 'Belum ditentukan',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: _getTanggalValue() != null ? Colors.black87 : Colors.grey[500],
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
              ),
          
          ],
        ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.grey,
              ),
            ),
          ),
          const Text(': '),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogItem(LogBimbingan log) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  DateFormat('dd MMM yyyy').format(DateTime.parse(log.tanggal)),
                style: const TextStyle(
                  color: Colors.blue,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (log.dokumenPath != null)
                IconButton(
                  icon: const Icon(
                    Icons.attach_file,
                    size: 20,
                    color: Colors.blue,
                  ),
                  onPressed: () {
                    // Handle document opening
                  },
                  tooltip: 'Lihat dokumen',
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(log.catatan, style: const TextStyle(height: 1.5)),
        ],
      ),
    );
  }

  Widget _buildRevisiItem(Revisi revisi) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: revisi.isSudahRevisi ? Colors.green[50] : Colors.orange[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: revisi.isSudahRevisi ? Colors.green[200]! : Colors.orange[200]!,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.blue[100],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'BAB ${revisi.bab}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue[700],
                  ),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: revisi.isSudahRevisi ? Colors.green[100] : Colors.orange[100],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      revisi.isSudahRevisi ? Icons.check_circle : Icons.pending,
                      size: 14,
                      color: revisi.isSudahRevisi ? Colors.green[700] : Colors.orange[700],
                    ),
                    const SizedBox(width: 4),
                    Text(
                      revisi.isSudahRevisi ? 'Selesai' : 'Pending',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: revisi.isSudahRevisi ? Colors.green[700] : Colors.orange[700],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') {
                    _showEditRevisiDialog(revisi);
                  } else if (value == 'delete') {
                    _showDeleteRevisiDialog(revisi);
                  } else if (value == 'toggle') {
                    _toggleRevisiStatus(revisi);
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'toggle',
                    child: Row(
                      children: [
                        Icon(
                          revisi.isSudahRevisi ? Icons.undo : Icons.check,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Text(revisi.isSudahRevisi ? 'Tandai Belum Selesai' : 'Tandai Selesai'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit, size: 16),
                        SizedBox(width: 8),
                        Text('Edit'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete, size: 16, color: Colors.red),
                        SizedBox(width: 8),
                        Text('Hapus', style: TextStyle(color: Colors.red)),
                      ],
                    ),
                  ),
                ],
                child: const Icon(Icons.more_vert, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            revisi.deskripsiRevisi,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                Icons.calendar_today,
                size: 14,
                color: Colors.grey[600],
              ),
              const SizedBox(width: 4),
              Text(
                'Mulai: ${DateFormat('dd/MM/yyyy').format(revisi.tanggalMulai)}',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
              if (revisi.tanggalAkhir != null) ...[
                const SizedBox(width: 16),
                Icon(
                  Icons.event_available,
                  size: 14,
                  color: Colors.grey[600],
                ),
                const SizedBox(width: 4),
                Text(
                  'Target: ${DateFormat('dd/MM/yyyy').format(revisi.tanggalAkhir!)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  void _showAddRevisiDialog() {
    final TextEditingController deskripsiController = TextEditingController();
    final TextEditingController babController = TextEditingController();
    DateTime? tanggalAkhir;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Tambah Revisi'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: babController,
                  decoration: const InputDecoration(
                    labelText: 'Nomor BAB',
                    hintText: 'Contoh: 1, 2, 3',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: deskripsiController,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi Revisi',
                    hintText: 'Jelaskan revisi yang diperlukan',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        tanggalAkhir == null
                            ? 'Target Selesai: Belum dipilih'
                            : 'Target: ${DateFormat('dd/MM/yyyy').format(tanggalAkhir!)}',
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: DateTime.now().add(const Duration(days: 7)),
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(const Duration(days: 365)),
                        );
                        if (date != null) {
                          setState(() {
                            tanggalAkhir = date;
                          });
                        }
                      },
                      child: const Text('Pilih Tanggal'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('BATAL'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (deskripsiController.text.trim().isEmpty ||
                    babController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Mohon lengkapi semua field'),
                    ),
                  );
                  return;
                }

                try {
                  final revisi = Revisi(
                    id: 0,
                    bimbinganId: widget.bimbinganId,
                    bab: int.parse(babController.text.trim()),
                    deskripsiRevisi: deskripsiController.text.trim(),
                    tanggalMulai: DateTime.now(),
                    tanggalAkhir: tanggalAkhir,
                    isSudahRevisi: false,
                    tahapan: _bimbingan!.tahapan,
                  );

                  await DatabaseHelper.instance.insertRevisi(revisi.toMap());
                  await _loadRevisiData();
                  
                  if (mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Revisi berhasil ditambahkan'),
                      ),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Error: $e'),
                      ),
                    );
                  }
                }
              },
              child: const Text('SIMPAN'),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditRevisiDialog(Revisi revisi) {
    final TextEditingController deskripsiController = TextEditingController(text: revisi.deskripsiRevisi);
    final TextEditingController babController = TextEditingController(text: revisi.bab.toString());
    DateTime? tanggalAkhir = revisi.tanggalAkhir;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Edit Revisi'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: babController,
                  decoration: const InputDecoration(
                    labelText: 'Nomor BAB',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: deskripsiController,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi Revisi',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        tanggalAkhir == null
                            ? 'Target Selesai: Belum dipilih'
                            : 'Target: ${DateFormat('dd/MM/yyyy').format(tanggalAkhir!)}',
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: tanggalAkhir ?? DateTime.now().add(const Duration(days: 7)),
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(const Duration(days: 365)),
                        );
                        if (date != null) {
                          setState(() {
                            tanggalAkhir = date;
                          });
                        }
                      },
                      child: const Text('Ubah Tanggal'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('BATAL'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (deskripsiController.text.trim().isEmpty ||
                    babController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Mohon lengkapi semua field'),
                    ),
                  );
                  return;
                }

                try {
                  final updatedRevisi = revisi.copyWith(
                    bab: int.parse(babController.text.trim()),
                    deskripsiRevisi: deskripsiController.text.trim(),
                    tanggalAkhir: tanggalAkhir,
                  );

                  await DatabaseHelper.instance.updateRevisi(updatedRevisi.id!, updatedRevisi.toMap());
                  await _loadRevisiData();
                  
                  if (mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Revisi berhasil diperbarui'),
                      ),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Error: $e'),
                      ),
                    );
                  }
                }
              },
              child: const Text('SIMPAN'),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteRevisiDialog(Revisi revisi) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Revisi'),
        content: Text(
          'Apakah Anda yakin ingin menghapus revisi BAB ${revisi.bab}?\n\n"${revisi.deskripsiRevisi}"',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('BATAL'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await DatabaseHelper.instance.deleteRevisi(revisi.id!);
                await _loadRevisiData();
                
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Revisi berhasil dihapus'),
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error: $e'),
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('HAPUS'),
          ),
        ],
      ),
    );
  }

  void _toggleRevisiStatus(Revisi revisi) async {
    try {
      final updatedRevisi = revisi.copyWith(
        isSudahRevisi: !revisi.isSudahRevisi,
      );

      await DatabaseHelper.instance.updateRevisi(updatedRevisi.id!, updatedRevisi.toMap());
      await _loadRevisiData();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              updatedRevisi.isSudahRevisi
                  ? 'Revisi ditandai selesai'
                  : 'Revisi ditandai belum selesai',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
          ),
        );
      }
    }
  }

  void _showUpdateTahapanDialog(String newTahapan) {
    if (newTahapan == _bimbingan!.tahapan) return;

    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Update Tahapan'),
            content: Text(
              'Apakah Anda yakin ingin mengubah tahapan ke $newTahapan?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('BATAL'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  _updateTahapan(newTahapan);
                },
                child: const Text('UBAH'),
              ),
        ],
      ),
    );
  }

  void _showEditTanggalDialog() {
    final TextEditingController tanggalController = TextEditingController();
    final currentValue = _getTanggalValue();
    if (currentValue != null) {
      tanggalController.text = currentValue;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Edit ${_getTanggalTitle()}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: tanggalController,
              decoration: InputDecoration(
                labelText: _getTanggalTitle(),
                hintText: 'DD-MM-YYYY',
                prefixIcon: Icon(
                  Icons.calendar_today,
                  color: _getTanggalColor(),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: _getTanggalColor()),
                ),
              ),
              readOnly: true,
              onTap: () async {
                final DateTime? picked = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now(),
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2030),
                );
                if (picked != null) {
                  tanggalController.text = DateFormat('dd-MM-yyyy').format(picked);
                }
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('BATAL'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                final tahapan = _bimbingan!.tahapan!.toLowerCase();
                Map<String, dynamic> updateData = {};
                
                if (tahapan == 'proposal' || tahapan == 'seminar') {
                  updateData['tanggal_seminar'] = tanggalController.text.isEmpty ? null : tanggalController.text;
                } else if (tahapan == 'penyusunan' || tahapan == 'sidang') {
                  updateData['tanggal_sidang'] = tanggalController.text.isEmpty ? null : tanggalController.text;
                }

                await DatabaseHelper.instance.updateBimbingan(widget.bimbinganId, updateData);
                await _loadBimbinganDetail();
                
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('${_getTanggalTitle()} berhasil diperbarui'),
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error: $e'),
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _getTanggalColor(),
              foregroundColor: Colors.white,
            ),
            child: const Text('SIMPAN'),
          ),
        ],
      ),
    );
  }

  // Helper methods untuk card tanggal seminar/sidang
  bool _shouldShowTanggalCard() {
    if (_bimbingan?.tahapan == null) return false;
    final tahapan = _bimbingan!.tahapan.toLowerCase();
    return tahapan == 'proposal' || tahapan == 'seminar' || 
           tahapan == 'penyusunan' || tahapan == 'sidang';
  }

  String _getTanggalTitle() {
    if (_bimbingan?.tahapan == null) return 'Tanggal';
    final tahapan = _bimbingan!.tahapan.toLowerCase();
    if (tahapan == 'proposal' || tahapan == 'seminar') {
      return 'Tanggal Seminar';
    } else if (tahapan == 'penyusunan' || tahapan == 'sidang') {
      return 'Tanggal Sidang';
    }
    return 'Tanggal';
  }

  String? _getTanggalValue() {
    if (_bimbingan?.tahapan == null) return null;
    final tahapan = _bimbingan!.tahapan.toLowerCase();
    if (tahapan == 'proposal' || tahapan == 'seminar') {
      return _bimbingan!.tanggalSeminar;
    } else if (tahapan == 'penyusunan' || tahapan == 'sidang') {
      return _bimbingan!.tanggalSidang;
    }
    return null;
  }

  IconData _getTanggalIcon() {
    if (_bimbingan?.tahapan == null) return Icons.event;
    final tahapan = _bimbingan!.tahapan.toLowerCase();
    if (tahapan == 'proposal' || tahapan == 'seminar') {
      return Icons.ac_unit;
    } else if (tahapan == 'penyusunan' || tahapan == 'sidang') {
      return Icons.gavel;
    }
    return Icons.event;
  }

  Color _getTanggalColor() {
    if (_bimbingan?.tahapan == null) return Colors.blue;
    final tahapan = _bimbingan!.tahapan.toLowerCase();
    if (tahapan == 'proposal' || tahapan == 'seminar') {
      return Colors.blue;
    } else if (tahapan == 'penyusunan' || tahapan == 'sidang') {
      return Colors.green;
    }
    return Colors.blue;
  }

  Color _getProgressColor(double progress) {
    if (progress >= 0.8) return Colors.green;
    if (progress >= 0.5) return Colors.orange;
    return Colors.red;
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Aktif':
        return Colors.green;
      case 'Tidak Aktif':
        return Colors.red;
      case 'Selesai':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  Widget? _buildFloatingActionButton() {
    if (_bimbingan?.kategori == 'Penguji') {
      return FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PenilaianPengujiScreen(
                bimbinganId: widget.bimbinganId,
                judulSkripsi: _bimbingan!.judulSkripsi,
                namaMahasiswa: _bimbingan!.namaMahasiswa ?? '',
                tahapan: _bimbingan!.tahapan,
              ),
            ),
          ).then((value) {
            if (value == true) {
              _loadBimbinganDetail();
            }
          });
        },
        icon: const Icon(Icons.assessment),
        label: const Text('Penilaian'),
        backgroundColor: Colors.orange,
      );
    } else if (_bimbingan?.tahapan != 'Penyusunan') {
      return FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => LogBimbinganScreen(
                bimbinganId: widget.bimbinganId,
              ),
            ),
          );
          if (result == true) {
            _loadBimbinganDetail();
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('Log Bimbingan'),
      );
    }
    return null;
  }

  Future<void> _generateLaporanPdf() async {
    if (_bimbingan == null) return;

    try {
      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 16),
              Text('Membuat laporan PDF...'),
            ],
          ),
        ),
      );

      // Generate PDF
      // Load log bimbingan dan revisi
      final logBimbinganData = await DatabaseHelper.instance.getLogBimbinganWithDocs(widget.bimbinganId);
      final revisiData = await DatabaseHelper.instance.getRevisiByBimbingan(widget.bimbinganId);
      
      // Convert to model objects
      final logBimbingan = logBimbinganData.map((data) => LogBimbingan.fromMap(data)).toList();
      final revisiList = revisiData.map((data) => Revisi.fromMap(data)).toList();
      
      final filePath = await PdfHelper.generateLaporanBimbinganPdf(
        _bimbingan!,
        logBimbingan,
        revisiList,
      );

      // Close loading dialog
      if (mounted) Navigator.pop(context);

      // Share PDF
      await PdfHelper.sharePdf(filePath);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Laporan PDF berhasil dibuat'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      // Close loading dialog if still open
      if (mounted) Navigator.pop(context);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error membuat PDF: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  String _getGradeDescription(String grade) {
    switch (grade) {
      case 'A': return '80 - 100 (Sangat Baik)';
      case 'AB': return '75 - 79,99 (Baik Sekali)';
      case 'B': return '70 - 74,99 (Baik)';
      case 'BC': return '65 - 69,99 (Cukup Baik)';
      case 'C': return '60 - 64,99 (Cukup)';
      case 'CD': return '55 - 59,99 (Kurang Baik)';
      case 'D': return '40 - 54,99 (Kurang)';
      case 'E': return '0 - 39,99 (Sangat Kurang)';
      default: return '';
    }
  }

  Color _getGradeColor(String grade) {
    switch (grade) {
      case 'A': return Colors.green[700]!;
      case 'AB': return Colors.green[600]!;
      case 'B': return Colors.green[500]!;
      case 'BC': return Colors.orange[600]!;
      case 'C': return Colors.orange[500]!;
      case 'CD': return Colors.orange[400]!;
      case 'D': return Colors.red[400]!;
      case 'E': return Colors.red[600]!;
      default: return Colors.grey;
    }
  }
}
