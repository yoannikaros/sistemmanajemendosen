import 'package:flutter/material.dart';
import 'prodi_management_screen.dart';
import 'angkatan_management_screen.dart';
import 'semester_management_screen.dart';
import 'mahasiswa_management_screen.dart';
import 'backup_restore_screen.dart';

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manajemen Data'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.school, color: Colors.blue),
              title: const Text('Program Studi'),
              subtitle: const Text('Kelola data program studi'),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ProdiManagementScreen(),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          
          Card(
            child: ListTile(
              leading: const Icon(Icons.groups, color: Colors.green),
              title: const Text('Angkatan'),
              subtitle: const Text('Kelola data angkatan mahasiswa'),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AngkatanManagementScreen(),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          
          Card(
            child: ListTile(
              leading: const Icon(Icons.calendar_today, color: Colors.orange),
              title: const Text('Semester'),
              subtitle: const Text('Kelola data semester akademik'),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const SemesterManagementScreen(),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          
          Card(
            child: ListTile(
              leading: const Icon(Icons.person, color: Colors.purple),
              title: const Text('Mahasiswa'),
              subtitle: const Text('Kelola data mahasiswa'),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const MahasiswaManagementScreen(),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          
          Card(
            child: ListTile(
              leading: const Icon(Icons.backup, color: Colors.teal),
              title: const Text('Backup & Restore'),
              subtitle: const Text('Kelola backup dan restore data'),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const BackupRestoreScreen(),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 24),
          
          Card(
            color: Colors.red[50],
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.warning, color: Colors.red[700]),
                      const SizedBox(width: 8),
                      Text(
                        'Perhatian',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.red[700],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Pastikan untuk mengatur data Program Studi dan Angkatan terlebih dahulu sebelum menambahkan mata kuliah atau mahasiswa bimbingan.',
                    style: TextStyle(color: Colors.red[600]),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
