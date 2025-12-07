import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../helpers/database_helper.dart';
import '../../../models/angkatan.dart';
import '../../../models/prodi.dart';

class AngkatanFormScreen extends StatefulWidget {
  final Angkatan? angkatan;

  const AngkatanFormScreen({super.key, this.angkatan});

  @override
  State<AngkatanFormScreen> createState() => _AngkatanFormScreenState();
}

class _AngkatanFormScreenState extends State<AngkatanFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tahunController = TextEditingController();
  final _jumlahMahasiswaController = TextEditingController();
  bool _isLoading = false;
  List<Prodi> _prodiList = [];
  int? _selectedProdiId;

  @override
  void initState() {
    super.initState();
    _loadProdiList();
    if (widget.angkatan != null) {
      _tahunController.text = widget.angkatan!.tahun.toString();
      _jumlahMahasiswaController.text = widget.angkatan!.jumlahMahasiswa.toString();
      _selectedProdiId = widget.angkatan!.prodiId;
    }
  }

  @override
  void dispose() {
    _tahunController.dispose();
    _jumlahMahasiswaController.dispose();
    super.dispose();
  }

  Future<void> _loadProdiList() async {
    setState(() => _isLoading = true);
    try {
      final db = await DatabaseHelper.instance.database;
      final prodiData = await db.query('prodi', orderBy: 'nama ASC');
      setState(() {
        _prodiList = prodiData.map((e) => Prodi.fromMap(e)).toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading program studi: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _saveAngkatan() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedProdiId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan pilih program studi'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final db = await DatabaseHelper.instance.database;
      
      final angkatan = Angkatan(
        id: widget.angkatan?.id,
        prodiId: _selectedProdiId!,
        tahun: int.parse(_tahunController.text),
        jumlahMahasiswa: int.parse(_jumlahMahasiswaController.text),
      );

      if (widget.angkatan == null) {
        // Insert new angkatan
        await db.insert('angkatan', angkatan.toMap());
      } else {
        // Update existing angkatan
        await db.update(
          'angkatan',
          angkatan.toMap(),
          where: 'id = ?',
          whereArgs: [angkatan.id],
        );
      }

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(
          widget.angkatan == null ? 'Tambah Angkatan' : 'Edit Angkatan',
          style: const TextStyle(color: Colors.black87),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: _isLoading && _prodiList.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : _buildForm(),
    );
  }

  Widget _buildForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildInfoCard(),
            const SizedBox(height: 24),
            _buildFormFields(),
            const SizedBox(height: 32),
            _buildSubmitButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard() {
    return Card(
      elevation: 0,
      color: Colors.purple.withOpacity(0.1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              Icons.info_outline_rounded,
              color: Colors.purple[700],
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                widget.angkatan == null
                    ? 'Tambahkan angkatan baru untuk mengelola data mahasiswa.'
                    : 'Edit informasi angkatan yang sudah ada.',
                style: TextStyle(
                  color: Colors.purple[700],
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFormFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildProdiDropdown(),
        const SizedBox(height: 16),
        _buildTextField(
          controller: _tahunController,
          label: 'Tahun Angkatan',
          hint: 'Contoh: 2023',
          icon: Icons.calendar_today_rounded,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Tahun angkatan tidak boleh kosong';
            }
            if (int.tryParse(value) == null) {
              return 'Tahun harus berupa angka';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        _buildTextField(
          controller: _jumlahMahasiswaController,
          label: 'Jumlah Mahasiswa',
          hint: 'Contoh: 120',
          icon: Icons.people_rounded,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Jumlah mahasiswa tidak boleh kosong';
            }
            if (int.tryParse(value) == null) {
              return 'Jumlah mahasiswa harus berupa angka';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildProdiDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Program Studi',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<int>(
          value: _selectedProdiId,
          decoration: InputDecoration(
            hintText: 'Pilih Program Studi',
            prefixIcon: const Icon(Icons.school_rounded),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Theme.of(context).primaryColor, width: 1),
            ),
          ),
          items: _prodiList.map((Prodi prodi) {
            return DropdownMenuItem<int>(
              value: prodi.id,
              child: Text('${prodi.nama} (${prodi.jenjang})'),
            );
          }).toList(),
          onChanged: (int? newValue) {
            setState(() {
              _selectedProdiId = newValue;
            });
          },
          validator: (value) {
            if (value == null) {
              return 'Program studi tidak boleh kosong';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Theme.of(context).primaryColor, width: 1),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red, width: 1),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red, width: 1),
            ),
          ),
          validator: validator,
        ),
      ],
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _saveAngkatan,
        style: ElevatedButton.styleFrom(
          backgroundColor: Theme.of(context).primaryColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 0,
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
                widget.angkatan == null ? 'Simpan Angkatan' : 'Update Angkatan',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }
}