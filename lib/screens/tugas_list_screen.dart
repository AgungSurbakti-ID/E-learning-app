import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../models/tugas_model.dart';
import '../services/data_service.dart';
import '../utils/app_theme.dart';
import 'tambah_tugas_screen.dart';
import 'detail_tugas_screen.dart';

class TugasListScreen extends StatefulWidget {
  final UserModel user;
  const TugasListScreen({super.key, required this.user});

  @override
  State<TugasListScreen> createState() => _TugasListScreenState();
}

class _TugasListScreenState extends State<TugasListScreen> {
  final DataService _dataService = DataService();
  List<TugasModel> tugasList = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadTugas();
  }

  Future<void> loadTugas() async {
    try {
      final data = await _dataService.getTugasList();
      if (!mounted) return;
      setState(() {
        tugasList = List<TugasModel>.from(data);
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        tugasList = [];
        isLoading = false;
      });
    }
  }

  String _deadlineLabel(String deadline) {
    final dl = DateTime.tryParse(deadline);
    if (dl == null) return 'Tanpa deadline';
    final diff = dl.difference(DateTime.now()).inDays;
    if (diff < 0) return 'Sudah lewat';
    if (diff == 0) return 'Hari ini';
    return '$diff hari lagi';
  }

  Color _deadlineColor(String deadline) {
    final dl = DateTime.tryParse(deadline);
    if (dl == null) return AppTheme.textTertiary;
    final diff = dl.difference(DateTime.now()).inDays;
    if (diff < 0) return AppTheme.textTertiary;
    if (diff == 0) return AppTheme.danger;
    if (diff <= 2) return AppTheme.warning;
    return AppTheme.success;
  }

  @override
  Widget build(BuildContext context) {
    final bool isDosen = widget.user.role.toLowerCase() == 'dosen';
    final now = DateTime.now();

    // Pisah tugas aktif & selesai/lewat
    final aktif = tugasList.where((t) {
      final dl = DateTime.tryParse(t.deadline) ?? now;
      return dl.isAfter(now);
    }).toList();
    final lewat = tugasList.where((t) {
      final dl = DateTime.tryParse(t.deadline) ?? now;
      return !dl.isAfter(now);
    }).toList();

    return Scaffold(
      backgroundColor: AppTheme.bgPage,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Daftar Tugas',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isLoading
                              ? 'Memuat...'
                              : '${aktif.length} tugas aktif',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isDosen)
                    GestureDetector(
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                TambahTugasScreen(user: widget.user),
                          ),
                        );
                        if (!mounted) return;
                        loadTugas();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppTheme.primary,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: AppTheme.glowShadow,
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.add_rounded,
                                color: Colors.white, size: 18),
                            SizedBox(width: 6),
                            Text(
                              'Tambah',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ── Body ──
            Expanded(
              child: isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                          color: AppTheme.primary))
                  : tugasList.isEmpty
                      ? _buildEmpty(isDosen)
                      : RefreshIndicator(
                          onRefresh: loadTugas,
                          color: AppTheme.primary,
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                            children: [
                              // Tugas Aktif
                              if (aktif.isNotEmpty) ...[
                                _SectionLabel(
                                    label: 'Aktif',
                                    count: aktif.length,
                                    color: AppTheme.primary),
                                const SizedBox(height: 10),
                                ...aktif.map((t) => _TugasCard(
                                      tugas: t,
                                      isDosen: isDosen,
                                      deadlineLabel: _deadlineLabel(t.deadline),
                                      deadlineColor: _deadlineColor(t.deadline),
                                      onTap: () async {
                                        await Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => DetailTugasScreen(
                                              tugas: t,
                                              user: widget.user,
                                            ),
                                          ),
                                        );
                                        if (!mounted) return;
                                        loadTugas();
                                      },
                                      onDelete: isDosen
                                          ? () async {
                                              await _dataService
                                                  .deleteTugas(t.id);
                                              if (!mounted) return;
                                              loadTugas();
                                            }
                                          : null,
                                    )),
                              ],

                              // Tugas Lewat Deadline
                              if (lewat.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                _SectionLabel(
                                    label: 'Deadline Lewat',
                                    count: lewat.length,
                                    color: AppTheme.textTertiary),
                                const SizedBox(height: 10),
                                ...lewat.map((t) => _TugasCard(
                                      tugas: t,
                                      isDosen: isDosen,
                                      deadlineLabel: 'Sudah lewat',
                                      deadlineColor: AppTheme.textTertiary,
                                      onTap: () async {
                                        await Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => DetailTugasScreen(
                                              tugas: t,
                                              user: widget.user,
                                            ),
                                          ),
                                        );
                                        if (!mounted) return;
                                        loadTugas();
                                      },
                                      onDelete: isDosen
                                          ? () async {
                                              await _dataService
                                                  .deleteTugas(t.id);
                                              if (!mounted) return;
                                              loadTugas();
                                            }
                                          : null,
                                    )),
                              ],
                            ],
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty(bool isDosen) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppTheme.primaryLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.assignment_outlined,
                color: AppTheme.primary, size: 36),
          ),
          const SizedBox(height: 16),
          const Text(
            'Belum ada tugas',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isDosen
                ? 'Tap tombol "Tambah" untuk membuat tugas baru'
                : 'Belum ada tugas dari dosen',
            style: const TextStyle(
                fontSize: 13, color: AppTheme.textSecondary),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ── Section Label ──
class _SectionLabel extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  const _SectionLabel(
      {required this.label, required this.count, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 16,
          decoration: BoxDecoration(
              color: color, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '$count',
            style: TextStyle(
                fontSize: 11, fontWeight: FontWeight.w700, color: color),
          ),
        ),
      ],
    );
  }
}

// ── Tugas Card ──
class _TugasCard extends StatelessWidget {
  final TugasModel tugas;
  final bool isDosen;
  final String deadlineLabel;
  final Color deadlineColor;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  const _TugasCard({
    required this.tugas,
    required this.isDosen,
    required this.deadlineLabel,
    required this.deadlineColor,
    required this.onTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.border),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: deadlineColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.assignment_rounded,
                  color: deadlineColor, size: 22),
            ),
            const SizedBox(width: 14),

            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tugas.judul,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tugas.deskripsi,
                    style: const TextStyle(
                        fontSize: 12, color: AppTheme.textSecondary),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      // Mata kuliah chip
                      if (tugas.mataKuliah != null &&
                          tugas.mataKuliah!.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryLight,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            tugas.mataKuliah!,
                            style: const TextStyle(
                                fontSize: 10,
                                color: AppTheme.primary,
                                fontWeight: FontWeight.w600),
                          ),
                        ),
                      const Spacer(),
                      // Deadline badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: deadlineColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.schedule_rounded,
                                size: 11, color: deadlineColor),
                            const SizedBox(width: 4),
                            Text(
                              deadlineLabel,
                              style: TextStyle(
                                  fontSize: 10,
                                  color: deadlineColor,
                                  fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Dosen: menu hapus / Mahasiswa: chevron
            const SizedBox(width: 4),
            if (isDosen && onDelete != null)
              PopupMenuButton<String>(
                onSelected: (v) {
                  if (v == 'hapus') onDelete!();
                },
                icon: const Icon(Icons.more_vert_rounded,
                    size: 18, color: AppTheme.textTertiary),
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'hapus',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline_rounded,
                            color: Colors.red, size: 18),
                        SizedBox(width: 8),
                        Text('Hapus',
                            style: TextStyle(color: Colors.red)),
                      ],
                    ),
                  ),
                ],
              )
            else
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Icon(Icons.chevron_right_rounded,
                    size: 20, color: AppTheme.textTertiary),
              ),
          ],
        ),
      ),
    );
  }
}