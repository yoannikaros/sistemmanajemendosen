import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../helpers/database_helper.dart';
import '../../../models/mahasiswa.dart';

class MahasiswaFormScreen extends StatefulWidget {
  final Mahasiswa? mahasiswa;

  const MahasiswaFormScreen({super.key, this.mahasiswa});

  @override
  State<MahasiswaFormScreen> createState() => _MahasiswaFormScreenState();
}

class _MahasiswaFormScreenState extends State<MahasiswaFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _nimController = TextEditingController();
  final _emailController = TextEditingController();
  final _noHpController = TextEditingController();
  
  bool _isLoading = false;
  List<Map<String, dynamic>> _prodiList = [];
  List<Map<String, dynamic>> _angkatanList = [];
  int? _selectedProdiId;
  int? _selectedAngkatanId;

  @override
  void initState() {
    super.initState();
    _loadProdiList();
    _loadAngkatanList();
    
    // Pre-fill form if editing
    if (widget.mahasiswa != null) {
      _namaController.text = widget.mahasiswa!.nama;
      _nimController.text = widget.mahasiswa!.nim;
      _emailController.text = widget.mahasiswa!.email ?? '';
      _noHpController.text = widget.mahasiswa!.noHp ?? '';
      _selectedProdiId = widget.mahasiswa!.prodiId;
      _selectedAngkatanId = widget.mahasiswa!.angkatanId;
    }
  }

  @override
  void dispose() {
    _namaController.dispose();
    _nimController.dispose();
    _emailController.dispose();
    _noHpController.dispose();
    super.dispose();
  }

  Future<void> _loadProdiList() async {
    try {
      final db = await DatabaseHelper.instance.database;
      final result = await db.query('prodi', orderBy: 'nama');
      setState(() {
        _prodiList = result;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading prodi: $e')),
        );
      }
    }
  }

  Future<void> _loadAngkatanList() async {
    try {
      final db = await DatabaseHelper.instance.database;
      final result = await db.query('angkatan', orderBy: 'tahun DESC');
      setState(() {
        _angkatanList = result;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading angkatan: $e')),
        );
      }
    }
  }

  Future<void> _saveMahasiswa() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    
    try {
      final db = await DatabaseHelper.instance.database;
      
      // Check if NIM already exists (for new mahasiswa)
      if (widget.mahasiswa == null) {
        final existingMahasiswa = await db.query(
          'mahasiswa',
          where: 'nim = ?',
          whereArgs: [_nimController.text],
        );
        
        if (existingMahasiswa.isNotEmpty) {
          setState(() => _isLoading = false);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('NIM sudah terdaftar'),
                backgroundColor: Colors.red,
              ),
            );
          }
          return;
        }
      }
      
      final mahasiswaData = {
        'nama': _namaController.text,
        'nim': _nimController.text,
        'prodi_id': _selectedProdiId,
        'angkatan_id': _selectedAngkatanId,
        'email': _emailController.text.isEmpty ? null : _emailController.text,
        'no_hp': _noHpController.text.isEmpty ? null : _noHpController.text,
      };

      if (widget.mahasiswa == null) {
        // Insert new mahasiswa
        await db.insert('mahasiswa', mahasiswaData);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Mahasiswa berhasil ditambahkan'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        // Update existing mahasiswa
        await db.update(
          'mahasiswa',
          mahasiswaData,
          where: 'id = ?',
          whereArgs: [widget.mahasiswa!.id],
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Mahasiswa berhasil diperbarui'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }

      setState(() => _isLoading = false);
      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.mahasiswa == null ? 'Tambah Mahasiswa' : 'Edit Mahasiswa'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildForm(),
    );
  }

  Widget _buildForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInfoCard(),
          const SizedBox(height: 24),
          _buildFormFields(),
          const SizedBox(height: 24),
          _buildSubmitButton(),
        ],
      ),
    );
  }

  Widget _buildInfoCard() {
    return Card(
      elevation: 0,
      color: Colors.blue.withOpacity(0.1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(widget.mahasiswa == null ? Icons.person_add : Icons.edit,
                    color: Colors.blue),
                const SizedBox(width: 8),
                Text(
                  widget.mahasiswa == null ? 'Tambah Mahasiswa Baru' : 'Edit Data Mahasiswa',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              widget.mahasiswa == null
                  ? 'Silakan isi data mahasiswa dengan lengkap dan benar'
                  : 'Perbarui data mahasiswa sesuai kebutuhan',
              style: TextStyle(color: Colors.grey[700]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFormFields() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Data Mahasiswa',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          _buildTextField(
            controller: _namaController,
            label: 'Nama Lengkap',
            icon: Icons.person,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Nama harus diisi';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          _buildTextField(
            controller: _nimController,
            label: 'NIM',
            icon: Icons.badge,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'NIM harus diisi';
              }
              return null;
            },
            readOnly: widget.mahasiswa != null, // NIM can't be changed when editing
          ),
          const SizedBox(height: 16),
          _buildProdiDropdown(),
          const SizedBox(height: 16),
          _buildAngkatanDropdown(),
          const SizedBox(height: 24),
          const Text(
            'Informasi Kontak (Opsional)',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          _buildTextField(
            controller: _emailController,
            label: 'Email',
            icon: Icons.email,
            keyboardType: TextInputType.emailAddress,
            validator: (value) {
              if (value != null && value.isNotEmpty) {
                if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
                  return 'Format email tidak valid';
                }
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          _buildTextField(
            controller: _noHpController,
            label: 'Nomor HP',
            icon: Icons.phone,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(15),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProdiDropdown() {
    return DropdownButtonFormField<int>(
      value: _selectedProdiId,
      decoration: InputDecoration(
        labelText: 'Program Studi',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        prefixIcon: const Icon(Icons.school),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
      items: _prodiList.map((prodi) {
        return DropdownMenuItem<int>(
          value: prodi['id'] as int,
          child: Text('${prodi['nama']} (${prodi['kode']})'),
        );
      }).toList(),
      onChanged: (value) {
        setState(() {
          _selectedProdiId = value;
        });
      },
      validator: (value) {
        if (value == null) {
          return 'Program Studi harus dipilih';
        }
        return null;
      },
      isExpanded: true,
    );
  }

  Widget _buildAngkatanDropdown() {
    return DropdownButtonFormField<int>(
      value: _selectedAngkatanId,
      decoration: InputDecoration(
        labelText: 'Angkatan',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        prefixIcon: const Icon(Icons.calendar_today),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
      items: _angkatanList.map((angkatan) {
        return DropdownMenuItem<int>(
          value: angkatan['id'] as int,
          child: Text('Angkatan ${angkatan['tahun']}'),
        );
      }).toList(),
      onChanged: (value) {
        setState(() {
          _selectedAngkatanId = value;
        });
      },
      validator: (value) {
        if (value == null) {
          return 'Angkatan harus dipilih';
        }
        return null;
      },
      isExpanded: true,
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
    bool readOnly = false,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        prefixIcon: Icon(icon),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
      validator: validator,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      readOnly: readOnly,
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _saveMahasiswa,
        style: ElevatedButton.styleFrom(
          backgroundColor: Theme.of(context).primaryColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: _isLoading
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : Text(
                widget.mahasiswa == null ? 'SIMPAN' : 'PERBARUI',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
      ),
    );
  }
}