// lib/screens/detail_tugas_screen.dart

import 'package:cloud_firestore/cloud_firestore.dart'; // ← Ditambahkan untuk mengambil data user
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/pengumpulan_model.dart';
import '../models/tugas_model.dart';
import '../models/user_model.dart';
import '../services/data_service.dart';
import '../utils/app_theme.dart';

class DetailTugasScreen extends StatefulWidget {
  final TugasModel tugas;
  final UserModel user;
  const DetailTugasScreen({super.key, required this.tugas, required this.user});

  @override
  State<DetailTugasScreen> createState() => _DetailTugasScreenState();
}

class _DetailTugasScreenState extends State<DetailTugasScreen> {
  final _dataService = DataService();

  PengumpulanModel? _pengumpulanSaya;
  List<PengumpulanModel> _semuaPengumpulan = [];

  bool _isLoading = true;
  bool _isMahasiswa = false;
  bool _isDosen = false;

  DateTime get _deadlineDateTime {
    return DateTime.tryParse(widget.tugas.deadline) ?? DateTime.now();
  }

  @override
  void initState() {
    super.initState();
    _isMahasiswa = widget.user.role.toLowerCase() == 'mahasiswa';
    _isDosen = widget.user.role.toLowerCase() == 'dosen';
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    if (_isMahasiswa) {
      _pengumpulanSaya = await _dataService.getPengumpulanByTugasDanMahasiswa(
          widget.tugas.id, widget.user.id);
    } else {
      final semua = await _dataService.getPengumpulanList();
      _semuaPengumpulan =
          semua.where((e) => e.tugasId == widget.tugas.id).toList();
    }
    setState(() => _isLoading = false);
  }

  Future<void> _bukaLink(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Link tidak valid.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak dapat membuka link. Pastikan browser/Google Drive terinstall.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _showKumpulkanDialog() async {
    final jawabanController = TextEditingController();
    final urlController = TextEditingController(); 

    if (_pengumpulanSaya != null && _pengumpulanSaya!.filePath.isNotEmpty) {
      urlController.text = _pengumpulanSaya!.filePath;
    }

    await showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_pengumpulanSaya == null
            ? 'Kumpulkan Tugas'
            : 'Edit Pengumpulan'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(11),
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
                            'Cara upload jawaban:',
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
                        '1. Upload file jawaban ke Google Drive\n'
                        '2. Klik kanan → "Bagikan"\n'
                        '3. Ubah akses ke "Siapa saja dengan link"\n'
                        '4. Salin link & tempel di bawah',
                        style: TextStyle(fontSize: 11, height: 1.6),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: jawabanController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Catatan / Keterangan (opsional)',
                    hintText: 'Tulis keterangan pengumpulan Anda...',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: urlController,
                  keyboardType: TextInputType.url,
                  decoration: InputDecoration(
                    labelText: 'Link File Jawaban (Google Drive / URL)',
                    hintText: 'https://drive.google.com/file/d/...',
                    prefixIcon: const Icon(Icons.link_rounded),
                    border: const OutlineInputBorder(),
                    suffixIcon: urlController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () => urlController.clear(),
                          )
                        : null,
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              final catatan = jawabanController.text.trim();
              final url = urlController.text.trim();

              if (catatan.isEmpty && url.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content:
                        Text('Silahkan isi keterangan atau masukkan link file!'),
                    backgroundColor: AppTheme.dangerColor,
                  ),
                );
                return;
              }

              if (url.isNotEmpty &&
                  !url.startsWith('http://') &&
                  !url.startsWith('https://')) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Link tidak valid, harus diawali https://'),
                    backgroundColor: AppTheme.dangerColor,
                  ),
                );
                return;
              }

              final pengumpulan = PengumpulanModel(
                id: _pengumpulanSaya?.id ??
                    DateTime.now().millisecondsSinceEpoch.toString(),
                tugasId: widget.tugas.id,
                mahasiswaId: widget.user.id,
                filePath: url, 
                tanggalKumpul: DateTime.now(),
                nilai: _pengumpulanSaya?.nilai,
              );

              await _dataService.submitTugas(pengumpulan);

              if (!dialogContext.mounted) return;
              Navigator.pop(dialogContext);

              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Tugas berhasil dikumpulkan!'),
                  backgroundColor: AppTheme.successColor,
                ),
              );
              _loadData();
            },
            child: const Text('Kumpulkan'),
          ),
        ],
      ),
    );
  }

  Future<void> _showBeriNilaiDialog(PengumpulanModel p) async {
    final nilaiController = TextEditingController(
      text: p.nilai != null ? p.nilai.toString() : '',
    );

    await showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Beri Nilai Tugas'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: nilaiController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Nilai (0-100)',
                border: OutlineInputBorder(),
              ),
            ),
            if (p.filePath.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text('File Jawaban Mahasiswa:',
                  style: TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 13)),
              const SizedBox(height: 6),
              _buildLinkPreview(p.filePath),
            ],
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              double parsedNilai =
                  double.tryParse(nilaiController.text) ?? 0.0;
              await _dataService.beriNilai(p.id, parsedNilai);

              if (!dialogContext.mounted) return;
              Navigator.pop(dialogContext);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Nilai berhasil disimpan!'),
                  backgroundColor: AppTheme.successColor,
                ),
              );
              _loadData();
            },
            child: const Text('Simpan Nilai'),
          ),
        ],
      ),
    );
  }

  Widget _buildLinkPreview(String url) {
    if (url.isEmpty) return const SizedBox.shrink();

    final isGDrive = url.contains('drive.google.com');

    return InkWell(
      onTap: () => _bukaLink(url),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.blue.shade50,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.blue.shade300),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.blue.shade100,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Icon(
                isGDrive ? Icons.folder_shared_rounded : Icons.link_rounded,
                color: Colors.blue.shade700,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isGDrive ? 'Buka di Google Drive' : 'Buka Link',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: Colors.blue.shade800,
                    ),
                  ),
                  Text(
                    url,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.blue.shade600,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ],
              ),
            ),
            Icon(Icons.open_in_new_rounded,
                color: Colors.blue.shade700, size: 16),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDeadlineLewat = DateTime.now().isAfter(_deadlineDateTime);

    return Scaffold(
      appBar: AppBar(title: Text(widget.tugas.judul)),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF00695C), Color(0xFF00897B)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            widget.tugas.mataKuliah ?? 'Mata Kuliah',
                            style: const TextStyle(
                                color: Colors.white, fontSize: 12),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          widget.tugas.judul,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.person,
                                color: Colors.white70, size: 14),
                            const SizedBox(width: 4),
                            Text(
                              widget.tugas.dosenNama ?? 'Dosen Pengampu',
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 12),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: isDeadlineLewat
                                ? Colors.red.withValues(alpha: 0.3)
                                : Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.access_time,
                                  color: Colors.white, size: 14),
                              const SizedBox(width: 6),
                              Text(
                                'Deadline: ${DateFormat('dd MMMM yyyy, HH:mm').format(_deadlineDateTime)}',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F5E9),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                                color: AppTheme.successColor
                                    .withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.folder_open,
                                  color: AppTheme.successColor, size: 20),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Format: ${widget.tugas.allowedFileTypesDescription}',
                                      style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500),
                                    ),
                                    if (widget.tugas.maxFileSize != null)
                                      Text(
                                        'Maksimal ukuran: ${widget.tugas.maxFileSize} MB',
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: AppTheme.textSecondary),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        if (widget.tugas.filePath != null &&
                            widget.tugas.filePath!.isNotEmpty) ...[
                          _sectionTitle('File Lampiran Dosen'),
                          const SizedBox(height: 8),
                          _buildLinkPreview(widget.tugas.filePath!),
                          const SizedBox(height: 20),
                        ],

                        _sectionTitle('Instruksi Tugas'),
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border:
                                Border.all(color: const Color(0xFFE0E0E0)),
                          ),
                          child: Text(widget.tugas.deskripsi,
                              style: const TextStyle(
                                  height: 1.7, fontSize: 14)),
                        ),
                        const SizedBox(height: 20),

                        if (_isMahasiswa) ...[
                          _sectionTitle('Status Pengumpulan'),
                          const SizedBox(height: 8),
                          _pengumpulanSaya == null
                              ? Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: isDeadlineLewat
                                        ? const Color(0xFFFFEBEE)
                                        : const Color(0xFFFFF8E1),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                        color: isDeadlineLewat
                                            ? AppTheme.dangerColor
                                            : AppTheme.warningColor),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        isDeadlineLewat
                                            ? Icons.cancel
                                            : Icons.warning_amber_rounded,
                                        color: isDeadlineLewat
                                            ? AppTheme.dangerColor
                                            : AppTheme.warningColor,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          isDeadlineLewat
                                              ? 'Deadline telah lewat! Tugas tidak bisa dikumpulkan.'
                                              : 'Belum dikumpulkan',
                                          style: TextStyle(
                                              color: isDeadlineLewat
                                                  ? AppTheme.dangerColor
                                                  : AppTheme.warningColor,
                                              fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE8F5E9),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                        color: AppTheme.successColor),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          const Icon(Icons.check_circle,
                                              color: AppTheme.successColor),
                                          const SizedBox(width: 8),
                                          const Text('Sudah Dikumpulkan',
                                              style: TextStyle(
                                                  color: AppTheme.successColor,
                                                  fontWeight:
                                                      FontWeight.bold)),
                                          const Spacer(),
                                          Text(
                                            DateFormat('dd/MM/yyyy HH:mm')
                                                .format(_pengumpulanSaya!
                                                    .tanggalKumpul),
                                            style: const TextStyle(
                                                color: AppTheme.textSecondary,
                                                fontSize: 12),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      if (_pengumpulanSaya!
                                          .filePath.isNotEmpty) ...[
                                        const Text('Link Jawaban:',
                                            style: TextStyle(
                                                fontWeight: FontWeight.w600,
                                                color: AppTheme.textSecondary,
                                                fontSize: 13)),
                                        const SizedBox(height: 4),
                                        _buildLinkPreview(
                                            _pengumpulanSaya!.filePath),
                                      ] else
                                        const Text(
                                          'Hanya berupa catatan teks',
                                          style: TextStyle(fontSize: 14),
                                        ),
                                      if (_pengumpulanSaya!.nilai !=
                                          null) ...[
                                        const Divider(height: 20),
                                        Row(
                                          children: [
                                            const Icon(Icons.grade,
                                                color: Colors.amber,
                                                size: 20),
                                            const SizedBox(width: 6),
                                            Text(
                                              'Nilai: ${_pengumpulanSaya!.nilai}',
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 16,
                                                  color:
                                                      AppTheme.primaryColor),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                          const SizedBox(height: 16),
                          if (!isDeadlineLewat)
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: _showKumpulkanDialog,
                                icon: Icon(_pengumpulanSaya == null
                                    ? Icons.upload_rounded
                                    : Icons.edit),
                                label: Text(_pengumpulanSaya == null
                                    ? 'KUMPULKAN TUGAS'
                                    : 'EDIT PENGUMPULAN'),
                                style: ElevatedButton.styleFrom(
                                    backgroundColor:
                                        const Color(0xFF00695C)),
                              ),
                            ),
                        ],

                        if (_isDosen) ...[
                          Row(
                            children: [
                              _sectionTitle('Pengumpulan Mahasiswa'),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryColor
                                      .withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${_semuaPengumpulan.length} pengumpulan',
                                  style: const TextStyle(
                                      color: AppTheme.primaryColor,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          if (_semuaPengumpulan.isEmpty)
                            const Center(
                              child: Padding(
                                padding: EdgeInsets.all(24),
                                child: Text(
                                  'Belum ada mahasiswa yang mengumpulkan.',
                                  style: TextStyle(
                                      color: AppTheme.textSecondary),
                                ),
                              ),
                            )
                          else
                            ..._semuaPengumpulan.map((p) => _PengumpulanCard(
                                  pengumpulan: p,
                                  onBeriNilai: () =>
                                      _showBeriNilaiDialog(p),
                                  linkPreview: p.filePath.isNotEmpty
                                      ? _buildLinkPreview(p.filePath)
                                      : null,
                                )),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _sectionTitle(String text) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 20,
          decoration: BoxDecoration(
            color: const Color(0xFF00695C),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          text,
          style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary),
        ),
      ],
    );
  }
}

class _PengumpulanCard extends StatelessWidget {
  final PengumpulanModel pengumpulan;
  final VoidCallback onBeriNilai;
  final Widget? linkPreview; 

  const _PengumpulanCard({
    required this.pengumpulan,
    required this.onBeriNilai,
    this.linkPreview,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  radius: 18,
                  backgroundColor: AppTheme.primaryColor,
                  child:
                      Icon(Icons.person, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // MODIFIKASI: Menggunakan FutureBuilder untuk mengambil Nama Mahasiswa dari collection 'users' secara langsung
                      FutureBuilder<DocumentSnapshot>(
                        future: FirebaseFirestore.instance
                            .collection('users')
                            .doc(pengumpulan.mahasiswaId)
                            .get(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return const Text(
                              'Memuat nama...',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.textSecondary),
                            );
                          }
                          
                          String namaMahasiswa = 'Mahasiswa Tidak Dikenal';
                          if (snapshot.hasData && snapshot.data!.exists) {
                            final data = snapshot.data!.data() as Map<String, dynamic>?;
                            // Pastikan field 'nama' atau 'name' sesuai dengan isi database users kamu
                            namaMahasiswa = data?['nama'] ?? data?['name'] ?? data?['fullName'] ?? 'Mahasiswa Tidak Dikenal';
                          }

                          return Text(
                            namaMahasiswa,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textPrimary,
                                fontSize: 14),
                          );
                        },
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'ID: ${pengumpulan.mahasiswaId}',
                        style: const TextStyle(
                            color: AppTheme.textSecondary, fontSize: 11),
                      ),
                      Text(
                        DateFormat('dd MMM yyyy, HH:mm')
                            .format(pengumpulan.tanggalKumpul),
                        style: const TextStyle(
                            color: AppTheme.textSecondary, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                if (pengumpulan.nilai != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.successColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Nilai: ${pengumpulan.nilai}',
                      style: const TextStyle(
                          color: AppTheme.successColor,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
              ],
            ),
            if (linkPreview != null) ...[
              const SizedBox(height: 10),
              const Text(
                'Link Jawaban:',
                style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondary,
                    fontSize: 13),
              ),
              const SizedBox(height: 4),
              linkPreview!,
            ],
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onBeriNilai,
                icon: const Icon(Icons.grade_outlined),
                label: Text(pengumpulan.nilai == null
                    ? 'Beri Nilai'
                    : 'Edit Nilai'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.primaryColor,
                  side: const BorderSide(color: AppTheme.primaryColor),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}