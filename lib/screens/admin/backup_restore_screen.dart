import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:convert';
import 'dart:io';
import '../../helpers/database_helper.dart';

class BackupRestoreScreen extends StatefulWidget {
  const BackupRestoreScreen({super.key});

  @override
  State<BackupRestoreScreen> createState() => _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends State<BackupRestoreScreen> {
  bool _isLoading = false;
  String _statusMessage = '';
  Map<String, dynamic>? _databaseInfo;

  @override
  void initState() {
    super.initState();
    _loadDatabaseInfo();
  }
  
  Future<void> _loadDatabaseInfo() async {
    try {
      final info = await DatabaseHelper.instance.getDatabaseInfo();
      setState(() {
        _databaseInfo = info;
      });
    } catch (e) {
      print('Error loading database info: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Backup & Restore Data'),
        backgroundColor: Colors.blue[600],
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.blue[600]!, Colors.blue[50]!],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header Card
                Card(
                  elevation: 8,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: LinearGradient(
                        colors: [Colors.blue[400]!, Colors.blue[600]!],
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.backup_rounded,
                          size: 48,
                          color: Colors.white,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Backup & Restore',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Kelola data aplikasi Anda dengan aman',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.white70,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                
                // Backup Section
                _buildActionCard(
                  title: 'Backup Data',
                  subtitle: 'Simpan semua data ke file backup',
                  icon: Icons.cloud_upload_rounded,
                  color: Colors.green,
                  onTap: _performBackup,
                ),
                const SizedBox(height: 16),
                
                // Restore Section
                _buildActionCard(
                  title: 'Restore Data',
                  subtitle: 'Pulihkan data dari file backup',
                  icon: Icons.cloud_download_rounded,
                  color: Colors.orange,
                  onTap: _performRestore,
                ),
                const SizedBox(height: 16),
                
                // Reset Section
                _buildActionCard(
                  title: 'Reset Database',
                  subtitle: 'Hapus semua data dan mulai dari awal',
                  icon: Icons.refresh_rounded,
                  color: Colors.red,
                  onTap: _showResetConfirmation,
                ),
                
                const SizedBox(height: 24),
                
                // Database Info Section
                if (_databaseInfo != null)
                  Container(
                    margin: EdgeInsets.only(bottom: 24),
                    padding: EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.storage, color: Colors.grey.shade700),
                            SizedBox(width: 8),
                            Text(
                              'Informasi Database',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey.shade800,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _buildInfoCard(
                                'Total Tabel',
                                '${_databaseInfo!['total_tables']}',
                                Icons.table_chart,
                                Colors.blue,
                              ),
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: _buildInfoCard(
                                'Total Data',
                                '${_databaseInfo!['total_rows']}',
                                Icons.data_usage,
                                Colors.green,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Detail per Tabel:',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade700,
                          ),
                        ),
                        SizedBox(height: 8),
                        ..._buildTableDetails(),
                      ],
                    ),
                  ),
                
                // Status Message
                if (_statusMessage.isNotEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: Colors.blue[600],
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _statusMessage,
                              style: TextStyle(
                                color: Colors.grey[700],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                
                // Loading Indicator
                if (_isLoading)
                  Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: Center(
                      child: CircularProgressIndicator(),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: _isLoading ? null : onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                color: Colors.grey[400],
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _performBackup() async {
    setState(() {
      _isLoading = true;
      _statusMessage = 'Memulai backup...';
    });

    try {
      // Export data from database
      final backupData = await DatabaseHelper.instance.exportDatabaseData();
      
      // Get external storage directory
      Directory? directory;
      if (Platform.isAndroid) {
        directory = await getExternalStorageDirectory();
      } else {
        directory = await getApplicationDocumentsDirectory();
      }
      
      if (directory == null) {
        throw Exception('Tidak dapat mengakses direktori penyimpanan');
      }
      
      // Create backup filename with timestamp
      final timestamp = DateTime.now();
      final fileName = 'dosen_backup_${timestamp.year}${timestamp.month.toString().padLeft(2, '0')}${timestamp.day.toString().padLeft(2, '0')}_${timestamp.hour.toString().padLeft(2, '0')}${timestamp.minute.toString().padLeft(2, '0')}.json';
      final file = File('${directory.path}/$fileName');
      
      // Write backup data to file
      await file.writeAsString(jsonEncode(backupData));
      
      setState(() {
        _statusMessage = 'Backup berhasil disimpan:\n${file.path}';
      });
      
      // Show success dialog
      _showSuccessDialog('Backup Berhasil', 'File backup telah disimpan di:\n${file.path}');
      
    } catch (e) {
      setState(() {
        _statusMessage = 'Error saat backup: $e';
      });
      _showErrorDialog('Backup Gagal', e.toString());
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _performRestore() async {
    try {
      // Pick backup file
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
        dialogTitle: 'Pilih file backup',
      );
      
      if (result == null || result.files.single.path == null) {
        return; // User canceled
      }
      
      setState(() {
        _isLoading = true;
        _statusMessage = 'Membaca file backup...';
      });
      
      // Read backup file
      final file = File(result.files.single.path!);
      final backupContent = await file.readAsString();
      final backupData = json.decode(backupContent) as Map<String, dynamic>;
      
      // Validate backup format
      if (!backupData.containsKey('data') || !backupData.containsKey('version')) {
        throw Exception('Format file backup tidak valid');
      }
      
      setState(() {
        _statusMessage = 'Memulai restore database...';
      });
      
      // Import data to database
      await DatabaseHelper.instance.importDatabaseData(backupData);
      
      setState(() {
        _statusMessage = 'Restore berhasil!';
      });
      
      // Reload database info
      await _loadDatabaseInfo();
      
      // Show success dialog
      _showSuccessDialog('Restore Berhasil', 'Data berhasil dipulihkan dari file backup.');
      
    } catch (e) {
      setState(() {
        _statusMessage = 'Error saat restore: $e';
      });
      _showErrorDialog('Restore Gagal', e.toString());
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _showResetConfirmation() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.warning, color: Colors.red),
              SizedBox(width: 8),
              Text('Konfirmasi Reset'),
            ],
          ),
          content: const Text(
            'Apakah Anda yakin ingin menghapus semua data? '
            'Tindakan ini tidak dapat dibatalkan. '
            'Pastikan Anda sudah membuat backup terlebih dahulu.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                _performReset();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Reset'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _performReset() async {
    setState(() {
      _isLoading = true;
      _statusMessage = 'Menghapus semua data...';
    });

    try {
      await DatabaseHelper.instance.resetDatabase();
      
      setState(() {
        _statusMessage = 'Database berhasil direset!';
      });
      
      // Reload database info
      await _loadDatabaseInfo();
      
      // Show success dialog
      _showSuccessDialog('Reset Berhasil', 'Semua data telah dihapus dan database telah direset.');
      
    } catch (e) {
      setState(() {
        _statusMessage = 'Error saat reset: $e';
      });
      _showErrorDialog('Reset Gagal', e.toString());
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }
  
  void _showSuccessDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green),
            SizedBox(width: 8),
            Text(title),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('OK'),
          ),
        ],
      ),
    );
  }
  
  void _showErrorDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.error, color: Colors.red),
            SizedBox(width: 8),
            Text(title),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('OK'),
          ),
        ],
      ),
    );
  }
  
  Widget _buildInfoCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
  
  List<Widget> _buildTableDetails() {
     if (_databaseInfo == null || _databaseInfo!['table_counts'] == null) {
       return [];
     }
     
     final tables = _databaseInfo!['table_counts'] as Map<String, dynamic>;
    return tables.entries.map((entry) {
      return Container(
        margin: EdgeInsets.only(bottom: 8),
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              entry.key,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade700,
              ),
            ),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.blue.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${entry.value} rows',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.blue.shade800,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      );
    }).toList();
  }
}