// lib/screens/tambah_tugas_screen.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/user_model.dart';
import '../models/tugas_model.dart';
import '../services/data_service.dart';
import '../services/notification_service.dart';
import '../utils/app_theme.dart';

class TambahTugasScreen extends StatefulWidget {
  final UserModel user;
  const TambahTugasScreen({super.key, required this.user});

  @override
  State<TambahTugasScreen> createState() => _TambahTugasScreenState();
}

class _TambahTugasScreenState extends State<TambahTugasScreen> {
  final _formKey = GlobalKey<FormState>();
  final _judulController = TextEditingController();
  final _deskripsiController = TextEditingController();
  final _maxSizeController = TextEditingController(text: '10');
  final _fileUrlController = TextEditingController();

  String? _selectedMataKuliah;
  DateTime? _deadline;
  bool _isLoading = false;
  final _dataService = DataService();

  final Map<String, bool> _allowedFileTypes = {
    'pdf': true, 'doc': true, 'docx': true,
    'jpg': true, 'jpeg': true, 'png': true,
    'zip': true, 'rar': true, 'txt': true,
    'dart': false, 'py': false, 'java': false,
    'cpp': false, 'js': false, 'html': false, 'css': false,
  };

  final List<String> _mataKuliahList = [
    'PEM.AP.BERGERAK',
    'Data Mining',
    'Basis Data',
    'Analisis dan Perancangan Sistem Informasi',
    'PBO',
    'ERP',
    'Sistem Operasi',
    'Matematika Diskrit',
    'KSI',
    'Metopel',
  ];

  @override
  void dispose() {
    _judulController.dispose();
    _deskripsiController.dispose();
    _maxSizeController.dispose();
    _fileUrlController.dispose();
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 23, minute: 59),
    );
    if (time == null) return;
    setState(() {
      _deadline = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    if (_deadline == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Silakan pilih deadline tugas!'),
        backgroundColor: AppTheme.warningColor,
      ));
      return;
    }

    final selectedTypes = _allowedFileTypes.entries
        .where((e) => e.value).map((e) => e.key).toList();
    if (selectedTypes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Pilih minimal 1 tipe file yang diizinkan!'),
        backgroundColor: AppTheme.warningColor,
      ));
      return;
    }

    final url = _fileUrlController.text.trim();
    if (url.isNotEmpty && !url.startsWith('http://') && !url.startsWith('https://')) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Link tidak valid, harus diawali https://'),
        backgroundColor: AppTheme.dangerColor,
      ));
      return;
    }

    setState(() => _isLoading = true);
    try {
      final maxSize = int.tryParse(_maxSizeController.text.trim()) ?? 10;
      final id = DateTime.now().millisecondsSinceEpoch.toString();

      final tugas = TugasModel(
        id: id,
        judul: _judulController.text.trim(),
        deskripsi: _deskripsiController.text.trim(),
        dosenNama: widget.user.fullName,
        mataKuliah: _selectedMataKuliah ?? '',
        deadline: _deadline!.toIso8601String(),
        fileName: null,
        filePath: url.isEmpty ? null : url,
        fileType: null,
        fileSize: null,
        allowedFileTypes: selectedTypes,
        maxFileSize: maxSize,
      );

      await _dataService.addTugas(tugas);

      // Jadwalkan notifikasi deadline
      await NotificationService.scheduleDeadlineNotif(
        id: id.hashCode.abs(),
        judulTugas: tugas.judul,
        deadline: _deadline!,
      );

      // Notif langsung ke dosen bahwa tugas berhasil dibuat
      await NotificationService.showNotif(
        id: DateTime.now().millisecond,
        title: 'Tugas Berhasil Dibuat',
        body: '"${tugas.judul}" telah dipublikasikan ke mahasiswa.',
      );

      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Tugas berhasil dibuat!'),
        backgroundColor: AppTheme.successColor,
      ));
      Navigator.pop(context);
    } catch (e) {
      setState(() => _isLoading = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Gagal membuat tugas: $e'),
        backgroundColor: AppTheme.dangerColor,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Buat Tugas Baru')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label('Judul Tugas'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _judulController,
                decoration: const InputDecoration(hintText: 'Contoh: Tugas 1 - Membuat Aplikasi Flutter'),
                validator: (v) => v == null || v.trim().isEmpty ? 'Judul wajib diisi' : null,
              ),
              const SizedBox(height: 16),

              _label('Mata Kuliah'),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _selectedMataKuliah,
                decoration: const InputDecoration(hintText: 'Pilih mata kuliah'),
                items: _mataKuliahList
                    .map((mk) => DropdownMenuItem(value: mk, child: Text(mk)))
                    .toList(),
                onChanged: (v) => setState(() => _selectedMataKuliah = v),
                validator: (v) => v == null || v.isEmpty ? 'Mata kuliah wajib dipilih' : null,
              ),
              const SizedBox(height: 16),

              _label('Deskripsi / Instruksi Tugas'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _deskripsiController,
                maxLines: 6,
                decoration: const InputDecoration(
                  hintText: 'Tuliskan instruksi tugas secara jelas...',
                  alignLabelWithHint: true,
                ),
                validator: (v) => v == null || v.trim().isEmpty ? 'Deskripsi wajib diisi' : null,
              ),
              const SizedBox(height: 16),

              _label('Deadline'),
              const SizedBox(height: 8),
              InkWell(
                onTap: _pickDeadline,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today, color: AppTheme.textSecondary),
                      const SizedBox(width: 12),
                      Text(
                        _deadline == null
                            ? 'Pilih tanggal dan waktu deadline'
                            : DateFormat('dd MMMM yyyy, HH:mm').format(_deadline!),
                        style: TextStyle(
                          color: _deadline == null ? AppTheme.textTertiary : AppTheme.textPrimary,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              _label('File Lampiran Dosen (Opsional)'),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.secondaryLight,
                  border: Border.all(color: AppTheme.secondary.withOpacity(0.3)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Icon(Icons.info_outline, color: AppTheme.secondary, size: 15),
                      const SizedBox(width: 6),
                      Text('Cara mendapatkan link Google Drive:',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.secondary)),
                    ]),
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
              TextFormField(
                controller: _fileUrlController,
                keyboardType: TextInputType.url,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'https://drive.google.com/file/d/...',
                  prefixIcon: const Icon(Icons.link_rounded),
                  suffixIcon: _fileUrlController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () { _fileUrlController.clear(); setState(() {}); })
                      : null,
                ),
              ),
              const SizedBox(height: 20),

              _label('Format File yang Diizinkan untuk Mahasiswa'),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Dokumen & Gambar', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.textSecondary)),
                    const SizedBox(height: 8),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      _chip('PDF', 'pdf', Icons.picture_as_pdf, Colors.red),
                      _chip('DOC', 'doc', Icons.description, Colors.blue),
                      _chip('DOCX', 'docx', Icons.description, Colors.blue),
                      _chip('JPG', 'jpg', Icons.image, Colors.green),
                      _chip('JPEG', 'jpeg', Icons.image, Colors.green),
                      _chip('PNG', 'png', Icons.image, Colors.green),
                      _chip('ZIP', 'zip', Icons.folder_zip, Colors.orange),
                      _chip('RAR', 'rar', Icons.folder_zip, Colors.orange),
                      _chip('TXT', 'txt', Icons.text_snippet, Colors.grey),
                    ]),
                    const SizedBox(height: 16),
                    Text('File Kode / Programming', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.textSecondary)),
                    const SizedBox(height: 8),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      _chip('Dart', 'dart', Icons.code, Colors.purple),
                      _chip('Python', 'py', Icons.code, Colors.purple),
                      _chip('Java', 'java', Icons.code, Colors.purple),
                      _chip('C++', 'cpp', Icons.code, Colors.purple),
                      _chip('JS', 'js', Icons.code, Colors.purple),
                      _chip('HTML', 'html', Icons.code, Colors.purple),
                      _chip('CSS', 'css', Icons.code, Colors.purple),
                    ]),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              _label('Batas Ukuran File (MB)'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _maxSizeController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(hintText: 'Contoh: 10', suffixText: 'MB'),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Batas ukuran wajib diisi';
                  final size = int.tryParse(v.trim());
                  if (size == null || size < 1 || size > 100) return 'Ukuran harus 1-100 MB';
                  return null;
                },
              ),
              const SizedBox(height: 28),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _simpan,
                  icon: _isLoading
                      ? const SizedBox(height: 18, width: 18,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Icon(Icons.send_rounded),
                  label: const Text('BUAT TUGAS'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(String label, String type, IconData icon, Color color) {
    final isSelected = _allowedFileTypes[type] ?? false;
    return FilterChip(
      label: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: isSelected ? Colors.white : color),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(
          color: isSelected ? Colors.white : AppTheme.textPrimary,
          fontSize: 12, fontWeight: FontWeight.w500)),
      ]),
      selected: isSelected,
      onSelected: (v) => setState(() => _allowedFileTypes[type] = v),
      selectedColor: color,
      checkmarkColor: Colors.white,
      backgroundColor: color.withOpacity(0.1),
      side: BorderSide(color: isSelected ? color : color.withOpacity(0.3)),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    );
  }

  Widget _label(String text) => Text(text,
    style: const TextStyle(fontWeight: FontWeight.w600, color: AppTheme.textPrimary));
}