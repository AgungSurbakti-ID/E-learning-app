// lib/screens/tambah_materi_screen.dart
import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../models/materi_model.dart';
import '../services/data_service.dart';
import '../utils/app_theme.dart';

class TambahMateriScreen extends StatefulWidget {
  final UserModel user;
  const TambahMateriScreen({super.key, required this.user});

  @override
  State<TambahMateriScreen> createState() => _TambahMateriScreenState();
}

class _TambahMateriScreenState extends State<TambahMateriScreen> {
  final _formKey = GlobalKey<FormState>();
  final _judulController = TextEditingController();
  final _mataKuliahController = TextEditingController();
  final _deskripsiController = TextEditingController();
  final _kontenController = TextEditingController();
  final _fileUrlController = TextEditingController(); // ← GANTI: URL lampiran
  bool _isLoading = false;
  final _dataService = DataService();

  final List<String> _mataKuliahList = [
    'Pemrograman Mobile',
    'Algoritma dan Struktur Data',
    'Basis Data',
    'Jaringan Komputer',
    'Kecerdasan Buatan',
    'Rekayasa Perangkat Lunak',
    'Sistem Operasi',
    'Matematika Diskrit',
    'Kalkulus',
    'Lainnya',
  ];

  @override
  void dispose() {
    _judulController.dispose();
    _mataKuliahController.dispose();
    _deskripsiController.dispose();
    _kontenController.dispose();
    _fileUrlController.dispose(); // ← GANTI
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;

    final url = _fileUrlController.text.trim();

    // Validasi URL jika diisi
    if (url.isNotEmpty &&
        !url.startsWith('http://') &&
        !url.startsWith('https://')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Link tidak valid, harus diawali https://'),
          backgroundColor: AppTheme.dangerColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    final materi = MateriModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      judulMateri: _judulController.text.trim(),
      deskripsi: _deskripsiController.text.trim(),
      konten: _kontenController.text.trim(),
      dosenId: widget.user.id,
      dosenNama: widget.user.fullName,
      mataKuliah: _mataKuliahController.text.trim(),
      tanggalUpload: DateTime.now(),
      fileName: null,       // ← tidak ada nama file lokal
      filePath: url.isEmpty ? null : url, // ← simpan URL sebagai filePath
      fileType: null,
      fileSize: null,
    );

    await _dataService.addMateri(materi);
    setState(() => _isLoading = false);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Materi berhasil ditambahkan!'),
        backgroundColor: AppTheme.successColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tambah Materi Baru'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Judul Materi
              TextFormField(
                controller: _judulController,
                decoration: const InputDecoration(
                  labelText: 'Judul Materi',
                  hintText: 'Contoh: Dasar Dasar Flutter Bagian 1',
                  prefixIcon: Icon(Icons.title_rounded),
                ),
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'Judul materi wajib diisi'
                    : null,
              ),
              const SizedBox(height: 20),

              // Mata Kuliah
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  labelText: 'Mata Kuliah',
                  prefixIcon: Icon(Icons.class_rounded),
                ),
                isExpanded: true,
                items: _mataKuliahList
                    .map((mk) => DropdownMenuItem(
                        value: mk,
                        child: Text(mk, style: const TextStyle(fontSize: 15))))
                    .toList(),
                onChanged: (v) => _mataKuliahController.text = v ?? '',
                validator: (v) =>
                    v == null || v.isEmpty ? 'Mata kuliah wajib dipilih' : null,
              ),
              const SizedBox(height: 20),

              // Deskripsi
              TextFormField(
                controller: _deskripsiController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi Singkat',
                  hintText: 'Tuliskan rangkuman atau poin pembahasan utama...',
                  alignLabelWithHint: true,
                  prefixIcon: Padding(
                    padding: EdgeInsets.only(bottom: 24),
                    child: Icon(Icons.notes_rounded),
                  ),
                ),
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'Deskripsi wajib diisi'
                    : null,
              ),
              const SizedBox(height: 20),

              // Konten
              TextFormField(
                controller: _kontenController,
                maxLines: 8,
                decoration: const InputDecoration(
                  labelText: 'Isi / Konten Materi Lengkap',
                  hintText:
                      'Tuliskan modul bacaan, link referensi, atau instruksi pengerjaan di sini...',
                  alignLabelWithHint: true,
                  prefixIcon: Padding(
                    padding: EdgeInsets.only(bottom: 140),
                    child: Icon(Icons.article_rounded),
                  ),
                ),
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'Konten materi wajib diisi'
                    : null,
              ),
              const SizedBox(height: 24),

              // ── GANTI: Input URL Lampiran ──
              Text('File Lampiran (Opsional)',
                  style: theme.textTheme.titleMedium?.copyWith(fontSize: 14)),
              const SizedBox(height: 8),

              // Info cara share
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  border: Border.all(color: Colors.blue.shade200),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.info_outline,
                            color: Colors.blue.shade700, size: 15),
                        const SizedBox(width: 6),
                        Text(
                          'Cara mendapatkan link Google Drive:',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.blue.shade700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      '1. Upload file ke Google Drive\n'
                      '2. Klik kanan → "Bagikan"\n'
                      '3. Ubah akses ke "Siapa saja dengan link"\n'
                      '4. Salin link & tempel di bawah',
                      style: TextStyle(fontSize: 11, height: 1.6),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // Field URL
              TextFormField(
                controller: _fileUrlController,
                keyboardType: TextInputType.url,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'Link File Lampiran (Google Drive / URL)',
                  hintText: 'https://drive.google.com/file/d/...',
                  prefixIcon: const Icon(Icons.link_rounded),
                  suffixIcon: _fileUrlController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _fileUrlController.clear();
                            setState(() {});
                          },
                        )
                      : null,
                ),
                // Tidak ada validator wajib karena opsional,
                // validasi format dilakukan di _simpan()
              ),
              const SizedBox(height: 36),

              // Tombol Simpan
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _simpan,
                  icon: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2.5),
                        )
                      : const Icon(Icons.check_circle_outline_rounded,
                          size: 20),
                  label: const Text('PUBLIKASIKAN MATERI'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}