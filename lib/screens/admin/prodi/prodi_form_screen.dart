import 'package:flutter/material.dart';
import '../../../helpers/database_helper.dart';
import '../../../models/prodi.dart';

class ProdiFormScreen extends StatefulWidget {
  final Prodi? prodi;

  const ProdiFormScreen({super.key, this.prodi});

  @override
  State<ProdiFormScreen> createState() => _ProdiFormScreenState();
}

class _ProdiFormScreenState extends State<ProdiFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _kodeController = TextEditingController();
  final _jenjangController = TextEditingController();
  bool _isLoading = false;

  final List<String> _jenjangOptions = ['D3', 'D4', 'S1', 'S2', 'S3'];

  @override
  void initState() {
    super.initState();
    if (widget.prodi != null) {
      _namaController.text = widget.prodi!.nama;
      _kodeController.text = widget.prodi!.kode!;
      _jenjangController.text = widget.prodi!.jenjang;
    }
  }

  @override
  void dispose() {
    _namaController.dispose();
    _kodeController.dispose();
    _jenjangController.dispose();
    super.dispose();
  }

  Future<void> _saveProdi() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final db = await DatabaseHelper.instance.database;
      
      final prodi = Prodi(
        id: widget.prodi?.id,
        nama: _namaController.text,
        kode: _kodeController.text,
        jenjang: _jenjangController.text,
      );

      if (widget.prodi == null) {
        // Insert new prodi
        await db.insert('prodi', prodi.toMap());
      } else {
        // Update existing prodi
        await db.update(
          'prodi',
          prodi.toMap(),
          where: 'id = ?',
          whereArgs: [prodi.id],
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
          widget.prodi == null ? 'Tambah Program Studi' : 'Edit Program Studi',
          style: const TextStyle(color: Colors.black87),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: _buildForm(),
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
      color: Colors.green.withOpacity(0.1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              Icons.info_outline_rounded,
              color: Colors.green[700],
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                widget.prodi == null
                    ? 'Tambahkan program studi baru untuk mengelola data akademik.'
                    : 'Edit informasi program studi yang sudah ada.',
                style: TextStyle(
                  color: Colors.green[700],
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
        _buildTextField(
          controller: _namaController,
          label: 'Nama Program Studi',
          hint: 'Contoh: Teknik Informatika',
          icon: Icons.school_rounded,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Nama program studi tidak boleh kosong';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        _buildTextField(
          controller: _kodeController,
          label: 'Kode Program Studi',
          hint: 'Contoh: TI',
          icon: Icons.code_rounded,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Kode program studi tidak boleh kosong';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        _buildDropdownField(),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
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

  Widget _buildDropdownField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Jenjang',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: _jenjangController.text.isNotEmpty ? _jenjangController.text : null,
          decoration: InputDecoration(
            hintText: 'Pilih Jenjang',
            prefixIcon: const Icon(Icons.grade_rounded),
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
          items: _jenjangOptions.map((String jenjang) {
            return DropdownMenuItem<String>(
              value: jenjang,
              child: Text(jenjang),
            );
          }).toList(),
          onChanged: (String? newValue) {
            if (newValue != null) {
              setState(() {
                _jenjangController.text = newValue;
              });
            }
          },
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Jenjang tidak boleh kosong';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _saveProdi,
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
                widget.prodi == null ? 'Simpan Program Studi' : 'Update Program Studi',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }
}