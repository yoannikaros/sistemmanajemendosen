import 'dart:io';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import '../../helpers/database_helper.dart';
import '../../helpers/pdf_helper.dart';

class KelasLaporanNilaiScreen extends StatefulWidget {
  final int kelasId;
  final String namaKelas;
  final int mataKuliahId;

  const KelasLaporanNilaiScreen({
    super.key,
    required this.kelasId,
    required this.namaKelas,
    required this.mataKuliahId,
  });

  @override
  State<KelasLaporanNilaiScreen> createState() => _KelasLaporanNilaiScreenState();
}

class _KelasLaporanNilaiScreenState extends State<KelasLaporanNilaiScreen> {
  bool _isLoading = false;
  File? _pdfFile;
  String _namaDosen = 'Dosen Pengampu';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      // Di sini kita bisa menambahkan pengambilan nama dosen dari database jika diperlukan
      // Untuk sekarang kita gunakan nilai default

      // Generate PDF saat layar dimuat
      await _generatePdf();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _generatePdf() async {
    setState(() => _isLoading = true);
    
    try {
      final pdfFile = await PdfHelper.generateNilaiKelasPdf(
        widget.kelasId,
        widget.namaKelas,
        _namaDosen,
      );
      
      setState(() {
        _pdfFile = pdfFile;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error pembuatan PDF: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _sharePdf() async {
    if (_pdfFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('File PDF belum dibuat')),
      );
      return;
    }

    try {
      await PdfHelper.sharePdf(_pdfFile!);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error membagikan PDF: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Laporan Nilai - ${widget.namaKelas}'),
        actions: [
          if (_pdfFile != null)
            IconButton(
              icon: const Icon(Icons.share),
              tooltip: 'Bagikan PDF',
              onPressed: _sharePdf,
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: _generatePdf,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildContent(),
      persistentFooterButtons: [
        ElevatedButton.icon(
          icon: const Icon(Icons.share),
          label: const Text('Bagikan PDF'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blue,
            foregroundColor: Colors.white,
          ),
          onPressed: _sharePdf,
        ),
        ElevatedButton.icon(
          icon: const Icon(Icons.print),
          label: const Text('Cetak'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green,
            foregroundColor: Colors.white,
          ),
          onPressed: () {
            if (_pdfFile != null) {
              Printing.layoutPdf(
                onLayout: (_) => _pdfFile!.readAsBytes(),
                name: 'Nilai ${widget.namaKelas}',
                format: PdfPageFormat.a4,
              );
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('File PDF belum dibuat')),
              );
            }
          },
        ),
      ],
    );
  }

  Widget _buildContent() {
    if (_pdfFile == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            const Text('Gagal membuat file PDF'),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _generatePdf,
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        Expanded(
          child: PdfPreview(
            pdfFileName: 'nilai_${widget.namaKelas}.pdf',
            build: (format) => _pdfFile!.readAsBytes(),
            canChangeOrientation: false,
            canChangePageFormat: false,
            allowPrinting: true,
            allowSharing: true,
          ),
        ),
      ],
    );
  }
}
