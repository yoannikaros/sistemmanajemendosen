import 'package:flutter/material.dart';
import '../../helpers/database_helper.dart';
import '../../models/kelas.dart';
import 'kelas_detail_screen.dart';
import 'kelas_form_screen.dart';

class KelasListScreen extends StatefulWidget {
  final int mataKuliahId;
  final String namaMataKuliah;

  const KelasListScreen({
    super.key,
    required this.mataKuliahId,
    required this.namaMataKuliah,
  });

  @override
  State<KelasListScreen> createState() => _KelasListScreenState();
}

class _KelasListScreenState extends State<KelasListScreen> {
  List<Kelas> _kelasList = [];
  Map<int, List<Map<String, dynamic>>> _jadwalMap = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadKelas();
  }

  Future<void> _loadKelas() async {
    setState(() => _isLoading = true);
    
    final result = await DatabaseHelper.instance.getKelasByMataKuliah(widget.mataKuliahId);
    final kelasList = result.map((map) => Kelas.fromMap(map)).toList();
    
    // Load jadwal for each kelas
    Map<int, List<Map<String, dynamic>>> jadwalMap = {};
    for (var kelas in kelasList) {
      if (kelas.id != null) {
        final jadwalList = await DatabaseHelper.instance.getJadwalKelas(kelas.id!);
        jadwalMap[kelas.id!] = jadwalList;
      }
    }

    setState(() {
      _kelasList = kelasList;
      _jadwalMap = jadwalMap;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Kelas - ${widget.namaMataKuliah}'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _kelasList.isEmpty
              ? _buildEmptyState()
              : _buildKelasList(),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _navigateToKelasForm(),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.class_outlined,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'Belum ada kelas',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap tombol + untuk menambah kelas',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKelasList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _kelasList.length,
      itemBuilder: (context, index) {
        final kelas = _kelasList[index];
        final kapasitasText = kelas.kapasitas != null ? '${kelas.jumlahMahasiswa ?? 0}/${kelas.kapasitas}' : '${kelas.jumlahMahasiswa ?? 0}';
        final kapasitasRatio = kelas.kapasitas != null && kelas.kapasitas! > 0 && kelas.jumlahMahasiswa != null
          ? kelas.jumlahMahasiswa! / kelas.kapasitas!
          : 0.0;
        
        // Generate a color based on capacity ratio
        Color statusColor;
        if (kapasitasRatio >= 0.9) {
          statusColor = Colors.red;
        } else if (kapasitasRatio >= 0.7) {
          statusColor = Colors.orange;
        } else if (kapasitasRatio >= 0.5) {
          statusColor = Colors.green;
        } else {
          statusColor = Colors.blue;
        }
        
        return Card(
          elevation: 3,
          margin: const EdgeInsets.only(bottom: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => KelasDetailScreen(
                    kelasId: kelas.id!,
                    namaKelas: kelas.nama,
                    mataKuliahId: widget.mataKuliahId,
                  ),
                ),
              ).then((value) {
                if (value == true) {
                  _loadKelas();
                }
              });
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header with class name and actions
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor.withOpacity(0.1),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(12),
                      topRight: Radius.circular(12),
                    ),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: Theme.of(context).primaryColor,
                        child: Text(
                          kelas.nama.substring(0, 1).toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          kelas.nama,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        tooltip: 'Edit Kelas',
                        onPressed: () => _navigateToKelasForm(kelas: kelas),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        tooltip: 'Hapus Kelas',
                        onPressed: () => _deleteKelas(kelas),
                      ),
                    ],
                  ),
                ),
                
                // Class description
                if (kelas.deskripsi != null && kelas.deskripsi!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: Text(
                      kelas.deskripsi!,
                      style: TextStyle(fontSize: 14, color: Colors.grey[700]),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                

                
                // Class statistics
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          // Student count info
                          Expanded(
                            child: _buildInfoItem(
                              icon: Icons.people,
                              iconColor: statusColor,
                              title: 'Mahasiswa',
                              value: kapasitasText,
                            ),
                          ),
                          
                          // Capacity visualization
                          if (kelas.kapasitas != null && kelas.kapasitas! > 0)
                            Expanded(
                              child: Column(
                                children: [
                                  const Text(
                                    'Kapasitas Terisi',
                                    style: TextStyle(fontSize: 12, color: Colors.grey),
                                  ),
                                  const SizedBox(height: 4),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(
                                      value: kapasitasRatio,
                                      backgroundColor: Colors.grey[200],
                                      valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                                      minHeight: 8,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${(kapasitasRatio * 100).toInt()}%',
                                    style: TextStyle(fontWeight: FontWeight.bold, color: statusColor),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      
                      // Waktu dan Lokasi info
                      const SizedBox(height: 12),
                      const Divider(height: 1),
                      const SizedBox(height: 12),
                      
                      // Jadwal dan Ruangan
                      Row(
                        children: [
                          // Jadwal info
                          Expanded(
                            child: _buildJadwalInfo(kelas),
                          ),
                          
                          // Ruangan info
                          Expanded(
                            child: _buildInfoItem(
                              icon: Icons.room,
                              iconColor: Colors.red,
                              title: 'Ruangan',
                              value: kelas.ruang ?? 'Belum diatur',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                
                // Grading buttons
                // Padding(
                //   padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                //   child: Row(
                //     mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                //     children: [
                //       _buildGradingButton(
                //         icon: Icons.assignment,
                //         label: 'Nilai UTS',
                //         color: Colors.orange,
                //         onTap: () => _showGradingDialog(kelas, 'UTS'),
                //       ),
                //       _buildGradingButton(
                //         icon: Icons.school,
                //         label: 'Nilai UAS',
                //         color: Colors.purple,
                //         onTap: () => _showGradingDialog(kelas, 'UAS'),
                //       ),
                //       _buildGradingButton(
                //         icon: Icons.bar_chart,
                //         label: 'Statistik',
                //         color: Colors.teal,
                //         onTap: () => _showNilaiStatistik(kelas),
                //       ),
                //     ],
                //   ),
                // ),
                
                // Action button
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(12),
                      bottomRight: Radius.circular(12),
                    ),
                  ),
                  child: Text(
                    'Tap untuk melihat detail',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Theme.of(context).primaryColor),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
  
  // Helper widget for jadwal info with multiple schedules
  Widget _buildJadwalInfo(Kelas kelas) {
    final jadwalList = _jadwalMap[kelas.id] ?? [];
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.access_time, size: 16, color: Colors.purple),
            const SizedBox(width: 4),
            const Text(
              'Jadwal',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        const SizedBox(height: 4),
        if (jadwalList.isEmpty)
          const Text(
            'Belum diatur',
            style: TextStyle(fontWeight: FontWeight.bold),
          )
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: jadwalList.take(2).map((jadwal) {
              return Text(
                '${jadwal['hari']}, ${jadwal['jam_mulai']} - ${jadwal['jam_selesai']}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              );
            }).toList() +
            (jadwalList.length > 2 ? [
              Text(
                '+${jadwalList.length - 2} jadwal lainnya',
                style: TextStyle(fontSize: 11, color: Colors.grey[600], fontStyle: FontStyle.italic),
              )
            ] : []),
          ),
      ],
    );
  }

  // Helper widget for info items
  Widget _buildInfoItem({required IconData icon, required Color iconColor, required String title, required String value}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: iconColor),
            const SizedBox(width: 4),
            Text(
              title,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
  
  // Helper widget for grading buttons
  Widget _buildGradingButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            border: Border.all(color: color.withOpacity(0.5)),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  // Dialog untuk melihat statistik nilai kelas
  void _showNilaiStatistik(Kelas kelas) async {
    // Mendapatkan daftar nilai mahasiswa di kelas ini
    final nilaiList = await DatabaseHelper.instance.getNilaiByKelas(kelas.id!);
    
    if (!mounted) return;
    
    if (nilaiList.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak ada data nilai di kelas ini')),
      );
      return;
    }
    
    // Hitung statistik nilai UTS
    double totalUTS = 0;
    double minUTS = 100;
    double maxUTS = 0;
    int countUTS = 0;
    
    // Hitung statistik nilai UAS
    double totalUAS = 0;
    double minUAS = 100;
    double maxUAS = 0;
    int countUAS = 0;
    
    // Hitung statistik nilai akhir
    double totalAkhir = 0;
    double minAkhir = 100;
    double maxAkhir = 0;
    
    // Hitung distribusi grade
    Map<String, int> gradeDistribution = {
      'A': 0, 'B+': 0, 'B': 0, 'C+': 0, 'C': 0, 'D': 0, 'E': 0
    };
    
    for (var nilai in nilaiList) {
      // UTS
      final uts = (nilai['uts'] as num?)?.toDouble() ?? 0.0;
      if (uts > 0) {
        totalUTS += uts;
        minUTS = uts < minUTS ? uts : minUTS;
        maxUTS = uts > maxUTS ? uts : maxUTS;
        countUTS++;
      }
      
      // UAS
      final uas = (nilai['uas'] as num?)?.toDouble() ?? 0.0;
      if (uas > 0) {
        totalUAS += uas;
        minUAS = uas < minUAS ? uas : minUAS;
        maxUAS = uas > maxUAS ? uas : maxUAS;
        countUAS++;
      }
      
      // Nilai Akhir
      final nilaiAkhir = (nilai['nilai_akhir'] as num?)?.toDouble() ?? 0.0;
      if (nilaiAkhir > 0) {
        totalAkhir += nilaiAkhir;
        minAkhir = nilaiAkhir < minAkhir ? nilaiAkhir : minAkhir;
        maxAkhir = nilaiAkhir > maxAkhir ? nilaiAkhir : maxAkhir;
      }
      
      // Grade
      final grade = nilai['grade'] as String? ?? 'E';
      if (gradeDistribution.containsKey(grade)) {
        gradeDistribution[grade] = (gradeDistribution[grade] ?? 0) + 1;
      }
    }
    
    // Hitung rata-rata
    final avgUTS = countUTS > 0 ? totalUTS / countUTS : 0.0;
    final avgUAS = countUAS > 0 ? totalUAS / countUAS : 0.0;
    final avgAkhir = nilaiList.isNotEmpty ? totalAkhir / nilaiList.length : 0.0;
    
    // Format angka
    String formatNilai(double nilai) {
      return nilai.toStringAsFixed(2);
    }
    
    // Tampilkan dialog dengan statistik
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Statistik Nilai - ${kelas.nama}'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // UTS Stats
              _buildStatistikSection(
                title: 'Nilai UTS',
                color: Colors.orange,
                icon: Icons.assignment,
                stats: [
                  'Rata-rata: ${formatNilai(avgUTS)}',
                  'Minimum: ${countUTS > 0 ? formatNilai(minUTS) : '-'}',
                  'Maksimum: ${countUTS > 0 ? formatNilai(maxUTS) : '-'}',
                  'Jumlah dinilai: $countUTS dari ${nilaiList.length}',
                ],
              ),
              
              const SizedBox(height: 16),
              
              // UAS Stats
              _buildStatistikSection(
                title: 'Nilai UAS',
                color: Colors.purple,
                icon: Icons.school,
                stats: [
                  'Rata-rata: ${formatNilai(avgUAS)}',
                  'Minimum: ${countUAS > 0 ? formatNilai(minUAS) : '-'}',
                  'Maksimum: ${countUAS > 0 ? formatNilai(maxUAS) : '-'}',
                  'Jumlah dinilai: $countUAS dari ${nilaiList.length}',
                ],
              ),
              
              const SizedBox(height: 16),
              
              // Nilai Akhir Stats
              _buildStatistikSection(
                title: 'Nilai Akhir',
                color: Colors.blue,
                icon: Icons.grade,
                stats: [
                  'Rata-rata: ${formatNilai(avgAkhir)}',
                  'Minimum: ${nilaiList.isNotEmpty ? formatNilai(minAkhir) : '-'}',
                  'Maksimum: ${nilaiList.isNotEmpty ? formatNilai(maxAkhir) : '-'}',
                ],
              ),
              
              const SizedBox(height: 16),
              
              // Grade Distribution
              _buildGradeDistribution(gradeDistribution, nilaiList.length),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('TUTUP'),
          ),
        ],
      ),
    );
  }
  
  // Widget untuk menampilkan bagian statistik
  Widget _buildStatistikSection({
    required String title,
    required Color color,
    required IconData icon,
    required List<String> stats,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: color,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const Divider(),
          ...stats.map((stat) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Text(stat),
          )),
        ],
      ),
    );
  }
  
  // Widget untuk menampilkan distribusi grade
  Widget _buildGradeDistribution(Map<String, int> distribution, int total) {
    // Warna untuk setiap grade
    final gradeColors = {
      'A': Colors.green.shade700,
      'B+': Colors.green,
      'B': Colors.lightGreen,
      'C+': Colors.amber,
      'C': Colors.orange,
      'D': Colors.deepOrange,
      'E': Colors.red,
    };
    
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.pie_chart, color: Colors.grey, size: 18),
              const SizedBox(width: 8),
              const Text(
                'Distribusi Grade',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const Divider(),
          ...distribution.entries.map((entry) {
            final grade = entry.key;
            final count = entry.value;
            final percentage = total > 0 ? (count / total * 100).toStringAsFixed(1) : '0';
            
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: gradeColors[grade] ?? Colors.grey,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      grade,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('$count mahasiswa ($percentage%)'),
                  Expanded(child: Container()),
                  // Progress bar
                  Container(
                    width: 100,
                    height: 8,
                    clipBehavior: Clip.hardEdge,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      color: Colors.grey.shade200,
                    ),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: total > 0 ? count / total : 0,
                      child: Container(color: gradeColors[grade] ?? Colors.grey),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
  
  // Dialog untuk penilaian UTS/UAS
  void _showGradingDialog(Kelas kelas, String tipe) async {
    // Mendapatkan daftar mahasiswa di kelas ini
    final mahasiswaList = await DatabaseHelper.instance.getMahasiswaByKelas(kelas.id!);
    
    if (!mounted) return;
    
    if (mahasiswaList.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak ada mahasiswa di kelas ini')),
      );
      return;
    }
    
    // Mendapatkan nilai mahasiswa
    final nilaiList = await DatabaseHelper.instance.getNilaiByKelas(kelas.id!);
    
    if (!mounted) return;
    
    // Tampilkan dialog dengan daftar mahasiswa dan nilai
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Penilaian $tipe - ${kelas.nama}'),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Masukkan nilai untuk setiap mahasiswa:'),
              const SizedBox(height: 16),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: mahasiswaList.length,
                  itemBuilder: (context, index) {
                    final mahasiswa = mahasiswaList[index];
                    // Cari nilai mahasiswa ini
                    final nilaiData = nilaiList.firstWhere(
                      (nilai) => nilai['mahasiswa_id'] == mahasiswa['id'],
                      orElse: () => {'uts': 0.0, 'uas': 0.0},
                    );
                    
                    // Ambil nilai UTS/UAS
                    final nilai = tipe == 'UTS' 
                        ? (nilaiData['uts'] as num?)?.toDouble() ?? 0.0
                        : (nilaiData['uas'] as num?)?.toDouble() ?? 0.0;
                    
                    // Controller untuk nilai
                    final nilaiController = TextEditingController(text: nilai > 0 ? nilai.toString() : '');
                    
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    mahasiswa['nama'] ?? '',
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  Text(
                                    mahasiswa['nim'] ?? '',
                                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: TextField(
                                controller: nilaiController,
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  labelText: 'Nilai $tipe',
                                  border: const OutlineInputBorder(),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                                ),
                                onChanged: (value) async {
                                  if (value.isEmpty) return;
                                  
                                  // Validasi nilai
                                  final nilaiDouble = double.tryParse(value);
                                  if (nilaiDouble == null || nilaiDouble < 0 || nilaiDouble > 100) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Nilai harus antara 0-100')),
                                    );
                                    return;
                                  }
                                  
                                  // Update nilai di database
                                  if (tipe == 'UTS') {
                                    await DatabaseHelper.instance.updateNilaiUTS(
                                      kelas.id!,
                                      mahasiswa['id'] as int,
                                      nilaiDouble,
                                    );
                                  } else {
                                    await DatabaseHelper.instance.updateNilaiUAS(
                                      kelas.id!,
                                      mahasiswa['id'] as int,
                                      nilaiDouble,
                                    );
                                  }
                                },
                              ),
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
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('TUTUP'),
          ),
        ],
      ),
    );
  }

  Future<void> _navigateToKelasForm({Kelas? kelas}) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => KelasFormScreen(
          mataKuliahId: widget.mataKuliahId,
          namaMataKuliah: widget.namaMataKuliah,
          kelas: kelas,
        ),
      ),
    );
    
    if (result == true) {
      _loadKelas();
    }
  }






  Future<void> _deleteKelas(Kelas kelas) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Kelas'),
        content: Text('Apakah Anda yakin ingin menghapus kelas "${kelas.nama}"?'),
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
        await DatabaseHelper.instance.deleteKelas(kelas.id!);
        _loadKelas();
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Kelas berhasil dihapus')),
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
}
