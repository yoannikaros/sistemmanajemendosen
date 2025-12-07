// import 'package:flutter/material.dart';
// import 'package:intl/intl.dart';
// import '../../helpers/database_helper.dart';
// import '../../models/nilai.dart';

// class KelasNilaiScreen extends StatefulWidget {
//   final int kelasId;
//   final String namaKelas;
//   final int mataKuliahId;
//   final int? selectedPertemuanId;

//   const KelasNilaiScreen({
//     super.key,
//     required this.kelasId,
//     required this.namaKelas,
//     required this.mataKuliahId,
//     this.selectedPertemuanId,
//   });

//   @override
//   State<KelasNilaiScreen> createState() => _KelasNilaiScreenState();
// }

// class _KelasNilaiScreenState extends State<KelasNilaiScreen> {
//   List<Map<String, dynamic>> _nilaiList = [];
//   List<Map<String, dynamic>> _pertemuanList = [];
//   bool _isLoading = true;
//   String _selectedKomponen = 'tugas';
//   // No need for _selectedPertemuanId since we can always reference widget.selectedPertemuanId

//   final List<Map<String, String>> _komponenNilai = [
//     {'key': 'tugas', 'label': 'Tugas (30%)'},
//     {'key': 'uts', 'label': 'UTS (30%)'},
//     {'key': 'uas', 'label': 'UAS (35%)'},
//     {'key': 'presensi', 'label': 'Presensi (5%)'},
//   ];

//   @override
//   void initState() {
//     super.initState();
//     _loadData();
//   }

//   Future<void> _loadData() async {
//     setState(() => _isLoading = true);
    
//     // Load pertemuan list
//     final pertemuanData = await DatabaseHelper.instance.getPertemuanByMataKuliah(widget.mataKuliahId);
    
//     // Load nilai list - note: pertemuan filtering not supported in database yet
//     final result = await DatabaseHelper.instance.getNilaiByKelas(widget.kelasId);
    
//     setState(() {
//       _pertemuanList = pertemuanData;
//       _nilaiList = result;
//       _isLoading = false;
//     });
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: Text('Nilai - ${widget.namaKelas}'),
//         actions: [
//           IconButton(
//             icon: const Icon(Icons.save),
//             onPressed: _saveAllNilai,
//           ),
//         ],
//       ),
//       body: _isLoading
//           ? const Center(child: CircularProgressIndicator())
//           : _nilaiList.isEmpty
//               ? _buildEmptyState()
//               : _buildContent(),
//     );
//   }

//   Widget _buildEmptyState() {
//     return Center(
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           Icon(
//             Icons.grade_outlined,
//             size: 64,
//             color: Colors.grey[400],
//           ),
//           const SizedBox(height: 16),
//           Text(
//             'Belum ada mahasiswa di kelas ini',
//             style: Theme.of(context).textTheme.titleMedium?.copyWith(
//               color: Colors.grey[600],
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildContent() {
//     return Column(
//       children: [
//         // Note: Nilai doesn't support pertemuan filtering in database schema yet
//         // If pre-selected pertemuan, show info text
//         if (widget.selectedPertemuanId != null)
//           Card(
//             margin: const EdgeInsets.all(16),
//             child: Padding(
//               padding: const EdgeInsets.all(16),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Row(
//                     children: [
//                       const Icon(Icons.info_outline, color: Colors.blue),
//                       const SizedBox(width: 8),
//                       Text(
//                         'Info Pertemuan',
//                         style: Theme.of(context).textTheme.titleMedium,
//                       ),
//                     ],
//                   ),
//                   const SizedBox(height: 12),
//                   Text(
//                     _getPertemuanInfo(widget.selectedPertemuanId!),
//                     style: Theme.of(context).textTheme.bodyLarge,
//                   ),
//                   const SizedBox(height: 12),
//                   const Text(
//                     'Catatan: Nilai tidak dapat difilter berdasarkan pertemuan karena keterbatasan skema database. '
//                     'Menampilkan semua nilai untuk kelas ini.',
//                     style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//         // If no pre-selected pertemuan, show komponen filter only
//         if (widget.selectedPertemuanId == null)
//           Card(
//             margin: const EdgeInsets.all(16),
//             child: Padding(
//               padding: const EdgeInsets.all(16),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text(
//                     'Filter Nilai',
//                     style: Theme.of(context).textTheme.titleMedium,
//                   ),
//                 ],
//               ),
//             ),
//           ),
        
//         // Komponen selector
//         Card(
//           margin: const EdgeInsets.all(16),
//           child: Padding(
//             padding: const EdgeInsets.all(16),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   'Pilih Komponen Nilai',
//                   style: Theme.of(context).textTheme.titleMedium,
//                 ),
//                 const SizedBox(height: 12),
//                 Wrap(
//                   spacing: 8,
//                   children: _komponenNilai.map((komponen) {
//                     final isSelected = _selectedKomponen == komponen['key'];
//                     return FilterChip(
//                       label: Text(komponen['label']!),
//                       selected: isSelected,
//                       onSelected: (selected) {
//                         setState(() {
//                           _selectedKomponen = komponen['key']!;
//                         });
//                       },
//                     );
//                   }).toList(),
//                 ),
//               ],
//             ),
//           ),
//         ),
        
//         // Nilai list
//         Expanded(
//           child: ListView.builder(
//             padding: const EdgeInsets.symmetric(horizontal: 16),
//             itemCount: _nilaiList.length,
//             itemBuilder: (context, index) {
//               final nilai = _nilaiList[index];
//               return Card(
//                 margin: const EdgeInsets.only(bottom: 8),
//                 child: ListTile(
//                   leading: CircleAvatar(
//                     backgroundColor: _getGradeColor(nilai['grade'] ?? 'E'),
//                     child: Text(
//                       nilai['grade'] ?? 'E',
//                       style: const TextStyle(
//                         color: Colors.white,
//                         fontWeight: FontWeight.bold,
//                       ),
//                     ),
//                   ),
//                   title: Text(
//                     nilai['nama_mahasiswa'] ?? 'Unknown',
//                     style: const TextStyle(fontWeight: FontWeight.bold),
//                   ),
//                   subtitle: Text('NIM: ${nilai['nim']}'),
//                   trailing: SizedBox(
//                     width: 80,
//                     child: TextFormField(
//                       initialValue: _getCurrentValue(nilai).toString(),
//                       keyboardType: TextInputType.number,
//                       textAlign: TextAlign.center,
//                       decoration: const InputDecoration(
//                         border: OutlineInputBorder(),
//                         contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
//                       ),
//                       onChanged: (value) {
//                         final newValue = double.tryParse(value) ?? 0;
//                         _updateNilai(index, newValue);
//                       },
//                     ),
//                   ),
//                 ),
//               );
//             },
//           ),
//         ),
//       ],
//     );
//   }

//   double _getCurrentValue(Map<String, dynamic> nilai) {
//     switch (_selectedKomponen) {
//       case 'tugas':
//         return (nilai['tugas'] ?? 0).toDouble();
//       case 'uts':
//         return (nilai['uts'] ?? 0).toDouble();
//       case 'uas':
//         return (nilai['uas'] ?? 0).toDouble();
//       case 'presensi':
//         return (nilai['presensi'] ?? 0).toDouble();
//       default:
//         return 0;
//     }
//   }

//   void _updateNilai(int index, double newValue) {
//     setState(() {
//       _nilaiList[index][_selectedKomponen] = newValue;
      
//       // Recalculate nilai akhir and grade
//       final nilai = _nilaiList[index];
//       final nilaiAkhir = Nilai.calculateNilaiAkhir(
//         tugas: (nilai['tugas'] ?? 0).toDouble(),
//         uts: (nilai['uts'] ?? 0).toDouble(),
//         uas: (nilai['uas'] ?? 0).toDouble(),
//         presensi: (nilai['presensi'] ?? 0).toDouble(),
//       );
//       final grade = Nilai.calculateGrade(nilaiAkhir);
      
//       _nilaiList[index]['nilai_akhir'] = nilaiAkhir;
//       _nilaiList[index]['grade'] = grade;
//     });
//   }

//   Color _getGradeColor(String grade) {
//     switch (grade) {
//       case 'A':
//       case 'A-':
//         return Colors.green;
//       case 'B+':
//       case 'B':
//       case 'B-':
//         return Colors.blue;
//       case 'C+':
//       case 'C':
//       case 'C-':
//         return Colors.orange;
//       case 'D':
//         return Colors.red;
//       default:
//         return Colors.grey;
//     }
//   }

//   Future<void> _saveAllNilai() async {
//     try {
//       for (final nilai in _nilaiList) {
//         await DatabaseHelper.instance.updateNilaiKelas(nilai['id'], nilai);
//       }
      
//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(content: Text('Semua nilai berhasil disimpan')),
//         );
//       }
//     } catch (e) {
//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(content: Text('Error: $e')),
//         );
//       }
//     }
//   }
  
//   // Helper to format date
//   String _formatDate(String dateStr) {
//     final date = DateTime.parse(dateStr);
//     return DateFormat('dd/MM/yyyy').format(date);
//   }
  
//   // Get formatted pertemuan info
//   String _getPertemuanInfo(int pertemuanId) {
//     final pertemuan = _pertemuanList.firstWhere(
//       (p) => p['id'] == pertemuanId, 
//       orElse: () => {'pertemuan_ke': '?', 'tanggal': DateTime.now().toString()}
//     );
//     return 'Pertemuan ${pertemuan['pertemuan_ke']} - ${_formatDate(pertemuan['tanggal'])}';
//   }
// }
