import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../helpers/database_helper.dart';
import '../../models/nilai.dart';

class NilaiRekapScreen extends StatefulWidget {
  final int mataKuliahId;
  final String namaMataKuliah;

  const NilaiRekapScreen({
    super.key,
    required this.mataKuliahId,
    required this.namaMataKuliah,
  });

  @override
  State<NilaiRekapScreen> createState() => _NilaiRekapScreenState();
}

class _NilaiRekapScreenState extends State<NilaiRekapScreen> {
  List<Nilai> _nilaiList = [];
  Map<String, int> _gradeDistribution = {};
  Map<String, double> _averageScores = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    
    final db = await DatabaseHelper.instance.database;
    final result = await db.rawQuery('''
      SELECT n.*, m.nama as nama_mahasiswa, m.nim
      FROM nilai n
      JOIN mahasiswa m ON n.mahasiswa_id = m.id
      WHERE n.mata_kuliah_id = ?
      ORDER BY n.nilai_akhir DESC
    ''', [widget.mataKuliahId]);

    final nilaiList = result.map((map) => Nilai.fromMap(map)).toList();
    
    // Calculate grade distribution
    final gradeCount = <String, int>{};
    for (final nilai in nilaiList) {
      final grade = nilai.grade ?? 'E';
      gradeCount[grade] = (gradeCount[grade] ?? 0) + 1;
    }

    // Calculate average scores
    final totalCount = nilaiList.length;
    double avgTugas = 0, avgUts = 0, avgUas = 0, avgPresensi = 0, avgAkhir = 0;
    
    if (totalCount > 0) {
      for (final nilai in nilaiList) {
        avgTugas += nilai.tugas;
        avgUts += nilai.uts;
        avgUas += nilai.uas;
        avgPresensi += nilai.presensi;
        avgAkhir += nilai.nilaiAkhir;
      }
      
      avgTugas /= totalCount;
      avgUts /= totalCount;
      avgUas /= totalCount;
      avgPresensi /= totalCount;
      avgAkhir /= totalCount;
    }

    setState(() {
      _nilaiList = nilaiList;
      _gradeDistribution = gradeCount;
      _averageScores = {
        'tugas': avgTugas,
        'uts': avgUts,
        'uas': avgUas,
        'presensi': avgPresensi,
        'akhir': avgAkhir,
      };
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Rekap Nilai - ${widget.namaMataKuliah}'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _nilaiList.isEmpty
              ? _buildEmptyState()
              : _buildContent(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.assessment_outlined,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'Belum ada data nilai',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Summary statistics
          _buildSummaryCard(),
          const SizedBox(height: 16),
          
          // Grade distribution chart
          _buildGradeDistributionCard(),
          const SizedBox(height: 16),
          
          // Average scores chart
          _buildAverageScoresCard(),
          const SizedBox(height: 16),
          
          // Detailed list
          _buildDetailedList(),
        ],
      ),
    );
  }

  Widget _buildSummaryCard() {
    final totalMahasiswa = _nilaiList.length;
    final lulus = _nilaiList.where((n) => (n.grade ?? 'E') != 'E').length;
    final tidakLulus = totalMahasiswa - lulus;
    final persentaseLulus = totalMahasiswa > 0 ? (lulus / totalMahasiswa * 100) : 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ringkasan',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildSummaryItem(
                    'Total Mahasiswa',
                    totalMahasiswa.toString(),
                    Icons.people,
                    Colors.blue,
                  ),
                ),
                Expanded(
                  child: _buildSummaryItem(
                    'Lulus',
                    lulus.toString(),
                    Icons.check_circle,
                    Colors.green,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _buildSummaryItem(
                    'Tidak Lulus',
                    tidakLulus.toString(),
                    Icons.cancel,
                    Colors.red,
                  ),
                ),
                Expanded(
                  child: _buildSummaryItem(
                    'Persentase Lulus',
                    '${persentaseLulus.toStringAsFixed(1)}%',
                    Icons.trending_up,
                    Colors.orange,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryItem(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: color,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildGradeDistributionCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Distribusi Grade',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: _gradeDistribution.isEmpty
                  ? const Center(child: Text('Tidak ada data'))
                  : PieChart(
                      PieChartData(
                        sections: _gradeDistribution.entries.map((entry) {
                          final color = _getGradeColor(entry.key);
                          return PieChartSectionData(
                            value: entry.value.toDouble(),
                            title: '${entry.key}\n${entry.value}',
                            color: color,
                            radius: 80,
                            titleStyle: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          );
                        }).toList(),
                        centerSpaceRadius: 40,
                        sectionsSpace: 2,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAverageScoresCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Rata-rata Nilai',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: 100,
                  barTouchData: BarTouchData(enabled: false),
                  titlesData: FlTitlesData(
                    show: true,
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          switch (value.toInt()) {
                            case 0:
                              return const Text('Tugas');
                            case 1:
                              return const Text('UTS');
                            case 2:
                              return const Text('UAS');
                            case 3:
                              return const Text('Presensi');
                            case 4:
                              return const Text('Akhir');
                            default:
                              return const Text('');
                          }
                        },
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        getTitlesWidget: (value, meta) {
                          return Text(value.toInt().toString());
                        },
                      ),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  barGroups: [
                    BarChartGroupData(
                      x: 0,
                      barRods: [
                        BarChartRodData(
                          toY: _averageScores['tugas'] ?? 0,
                          color: Colors.blue,
                          width: 20,
                        ),
                      ],
                    ),
                    BarChartGroupData(
                      x: 1,
                      barRods: [
                        BarChartRodData(
                          toY: _averageScores['uts'] ?? 0,
                          color: Colors.green,
                          width: 20,
                        ),
                      ],
                    ),
                    BarChartGroupData(
                      x: 2,
                      barRods: [
                        BarChartRodData(
                          toY: _averageScores['uas'] ?? 0,
                          color: Colors.orange,
                          width: 20,
                        ),
                      ],
                    ),
                    BarChartGroupData(
                      x: 3,
                      barRods: [
                        BarChartRodData(
                          toY: _averageScores['presensi'] ?? 0,
                          color: Colors.purple,
                          width: 20,
                        ),
                      ],
                    ),
                    BarChartGroupData(
                      x: 4,
                      barRods: [
                        BarChartRodData(
                          toY: _averageScores['akhir'] ?? 0,
                          color: Colors.red,
                          width: 20,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailedList() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Daftar Nilai Detail',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('Nama')),
                  DataColumn(label: Text('NIM')),
                  DataColumn(label: Text('Tugas')),
                  DataColumn(label: Text('UTS')),
                  DataColumn(label: Text('UAS')),
                  DataColumn(label: Text('Presensi')),
                  DataColumn(label: Text('Akhir')),
                  DataColumn(label: Text('Grade')),
                ],
                rows: _nilaiList.map((nilai) {
                  return DataRow(
                    cells: [
                      DataCell(Text(nilai.namaMahasiswa ?? '')),
                      DataCell(Text(nilai.nim ?? '')),
                      DataCell(Text(nilai.tugas.toStringAsFixed(1))),
                      DataCell(Text(nilai.uts.toStringAsFixed(1))),
                      DataCell(Text(nilai.uas.toStringAsFixed(1))),
                      DataCell(Text(nilai.presensi.toStringAsFixed(1))),
                      DataCell(Text(nilai.nilaiAkhir.toStringAsFixed(1))),
                      DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: _getGradeColor(nilai.grade ?? 'E'),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            nilai.grade ?? 'E',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getGradeColor(String grade) {
    switch (grade) {
      case 'A':
      case 'A-':
        return Colors.green;
      case 'B+':
      case 'B':
      case 'B-':
        return Colors.blue;
      case 'C+':
      case 'C':
      case 'C-':
        return Colors.orange;
      case 'D':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}
