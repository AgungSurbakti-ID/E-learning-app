// lib/screens/home_screen.dart

import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../models/tugas_model.dart';
import '../models/pengumpulan_model.dart';
import '../models/absensi_model.dart';
import '../services/data_service.dart';
import '../services/absensi_service.dart';
import '../services/notification_service.dart';
import '../utils/app_theme.dart';
import 'materi_list_screen.dart';
import 'tugas_list_screen.dart';
import 'profil_screen.dart';
import 'absensi_screen.dart';
import 'buat_sesi_absensi_screen.dart';

class HomeScreen extends StatefulWidget {
  final UserModel user;
  const HomeScreen({super.key, required this.user});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _idx = 0;
  void _goTo(int i) => setState(() => _idx = i);

  @override
  Widget build(BuildContext context) {
    final pages = [
      _DashboardTab(user: widget.user, goTo: _goTo),
      MateriListScreen(user: widget.user),
      TugasListScreen(user: widget.user),
      ProfilScreen(user: widget.user),
    ];
    return Scaffold(
      backgroundColor: AppTheme.bgPage,
      body: pages[_idx],
      bottomNavigationBar: _BottomNav(currentIndex: _idx, onTap: _goTo),
    );
  }
}

// ─── Bottom Nav ───────────────────────────────────────
class _BottomNav extends StatelessWidget {
  final int currentIndex;
  final void Function(int) onTap;
  const _BottomNav({required this.currentIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.home_rounded, Icons.home_outlined, 'Beranda'),
      (Icons.book_rounded, Icons.book_outlined, 'Materi'),
      (Icons.check_circle_rounded, Icons.check_circle_outline_rounded, 'Tugas'),
      (Icons.person_rounded, Icons.person_outline_rounded, 'Profil'),
    ];
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        border: const Border(top: BorderSide(color: AppTheme.border)),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, -4))
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            children: List.generate(items.length, (i) {
              final sel = i == currentIndex;
              final (iconFill, iconOut, label) = items[i];
              return Expanded(
                child: GestureDetector(
                  onTap: () => onTap(i),
                  behavior: HitTestBehavior.opaque,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 6),
                        decoration: BoxDecoration(
                          color: sel ? AppTheme.primaryLight : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Icon(sel ? iconFill : iconOut,
                            size: 22,
                            color: sel ? AppTheme.primary : AppTheme.textTertiary),
                      ),
                      const SizedBox(height: 2),
                      Text(label,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight:
                                sel ? FontWeight.w600 : FontWeight.w400,
                            color: sel
                                ? AppTheme.primary
                                : AppTheme.textTertiary,
                          )),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

// ─── Dashboard Tab ────────────────────────────────────
class _DashboardTab extends StatefulWidget {
  final UserModel user;
  final void Function(int) goTo;
  const _DashboardTab({required this.user, required this.goTo});

  @override
  State<_DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<_DashboardTab> {
  final _ds = DataService();

  int _materiCount = 0;
  int _tugasSelesai = 0;
  int _tugasAktif = 0;
  int _tugasBelumDikerjakan = 0;
  double _progressPersen = 0;
  List<TugasModel> _tugasDeadlineDekat = [];
  List<PengumpulanModel> _pengumpulanSaya = [];
  List<SesiAbsensiModel> _sesiAktif = [];
  bool _loading = true;

  List<Map<String, dynamic>> _notifList = [];
  bool _showNotifPanel = false;

  @override
  void initState() {
    super.initState();
    _loadSavedNotifs();
    _loadData();
  }

  Future<void> _loadSavedNotifs() async {
    final saved = await NotificationService.loadInAppNotifs();
    if (!mounted) return;
    setState(() {
      _notifList = saved.map(_deserializeNotif).toList();
    });
  }

  Map<String, dynamic> _deserializeNotif(Map<String, dynamic> n) {
    final type = n['type'] as String? ?? 'info';
    return {
      'icon': _iconForType(type),
      'color': _colorForType(type),
      'title': n['title'],
      'body': n['body'],
      'time': n['time'],
      'type': type,
    };
  }

  IconData _iconForType(String type) {
    switch (type) {
      case 'nilai':
        return Icons.grade_rounded;
      case 'deadline':
        return Icons.schedule_rounded;
      case 'deadline_today':
        return Icons.warning_rounded;
      default:
        return Icons.notifications_rounded;
    }
  }

  Color _colorForType(String type) {
    switch (type) {
      case 'nilai':
        return AppTheme.success;
      case 'deadline':
        return AppTheme.warning;
      case 'deadline_today':
        return AppTheme.danger;
      default:
        return AppTheme.primary;
    }
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final materi = await _ds.getMateriList();
      final tugas = await _ds.getTugasList();
      final pengumpulan = await _ds.getPengumpulanList();
      final sesiAktif = await AbsensiService.getSesiAktif();
      final now = DateTime.now();

      final pengSaya =
          pengumpulan.where((p) => p.mahasiswaId == widget.user.id).toList();

      final selesai = pengSaya.where((p) => p.nilai != null).length;

      final aktif = tugas.where((t) {
        final dl = DateTime.tryParse(t.deadline) ?? now;
        return dl.isAfter(now);
      }).toList();

      final sudahKumpulIds = pengSaya.map((p) => p.tugasId).toSet();
      final belumDikerjakan =
          aktif.where((t) => !sudahKumpulIds.contains(t.id)).length;

      final totalTugas = tugas.length;
      final progress =
          totalTugas == 0 ? 0.0 : (selesai / totalTugas).clamp(0.0, 1.0);

      final deadlineDekat = aktif.where((t) {
        final dl = DateTime.tryParse(t.deadline) ?? now;
        return dl.difference(now).inDays <= 3;
      }).toList()
        ..sort((a, b) {
          final dlA = DateTime.tryParse(a.deadline) ?? now;
          final dlB = DateTime.tryParse(b.deadline) ?? now;
          return dlA.compareTo(dlB);
        });

      final newNotifs = <Map<String, dynamic>>[];
      if (widget.user.role != 'dosen') {
        for (final t in deadlineDekat) {
          final alreadySeen =
              await NotificationService.isDeadlineNotifSeen(t.id);
          if (!alreadySeen) {
            final dl = DateTime.tryParse(t.deadline) ?? now;
            final diff = dl.difference(now).inDays;
            final title =
                diff == 0 ? 'Deadline Hari Ini!' : 'Deadline $diff Hari Lagi';
            final type = diff == 0 ? 'deadline_today' : 'deadline';

            await NotificationService.showNotif(
              id: t.id.hashCode.abs(),
              title: title,
              body: 'Segera kerjakan: ${t.judul}',
              isDeadline: true,
            );

            newNotifs.add({
              'icon': _iconForType(type),
              'color': _colorForType(type),
              'title': title,
              'body': t.judul,
              'time': 'Tugas',
              'type': type,
            });

            await NotificationService.markDeadlineNotifSeen(t.id);
          }
        }

        for (final p in pengSaya.where((p) => p.nilai != null)) {
          final uniqueKey = '${p.id}_${p.nilai}';
          final alreadySeen =
              await NotificationService.isNilaiNotifSeen(uniqueKey);
          if (!alreadySeen) {
            final tugasMatch = tugas.where((t) => t.id == p.tugasId);
            final judulTugas =
                tugasMatch.isNotEmpty ? tugasMatch.first.judul : 'Tugas';

            await NotificationService.showNotif(
              id: ('nilai_${p.id}').hashCode.abs(),
              title: '🎉 Nilai Keluar!',
              body: '$judulTugas: ${p.nilai}',
              isNilai: true,
            );

            newNotifs.add({
              'icon': Icons.grade_rounded,
              'color': AppTheme.success,
              'title': 'Nilai Keluar',
              'body': '$judulTugas: ${p.nilai}',
              'time': 'Tugas',
              'type': 'nilai',
            });

            await NotificationService.markNilaiNotifSeen(uniqueKey);
          }
        }
      }

      if (newNotifs.isNotEmpty) {
        final updated = [...newNotifs, ..._notifList];
        await NotificationService.saveInAppNotifs(
          updated
              .map((n) => {
                    'title': n['title'] as String,
                    'body': n['body'] as String,
                    'time': n['time'] as String,
                    'type': n['type'] as String? ?? 'info',
                  })
              .toList(),
        );
        if (!mounted) return;
        setState(() => _notifList = updated);
      }

      if (!mounted) return;
      setState(() {
        _materiCount = materi.length;
        _tugasSelesai = selesai;
        _tugasAktif = aktif.length;
        _tugasBelumDikerjakan = belumDikerjakan;
        _progressPersen = progress;
        _tugasDeadlineDekat = deadlineDekat.take(2).toList();
        _pengumpulanSaya = pengSaya;
        _sesiAktif = sesiAktif;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 11) return 'Selamat pagi';
    if (h < 15) return 'Selamat siang';
    if (h < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  Future<void> _clearNotifs() async {
    await NotificationService.clearInAppNotifs();
    if (!mounted) return;
    setState(() => _notifList = []);
  }

  @override
  Widget build(BuildContext context) {
    final isDosen = widget.user.role == 'dosen';
    return Scaffold(
      backgroundColor: AppTheme.bgPage,
      body: Stack(
        children: [
          RefreshIndicator(
            onRefresh: _loadData,
            color: AppTheme.primary,
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(child: _buildHeader(isDosen)),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                  sliver: SliverToBoxAdapter(
                    child: Transform.translate(
                      offset: const Offset(0, -20),
                      child: _buildProgressCard(isDosen),
                    ),
                  ),
                ),

                // ── Menu Utama ──
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionTitle('Menu Utama'),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _MenuCard(
                                gradient: AppTheme.indigoGradient,
                                icon: Icons.book_rounded,
                                title: 'Materi',
                                subtitle: isDosen
                                    ? 'Kelola bahan ajar'
                                    : 'Pelajari materi',
                                badge:
                                    _materiCount > 0 ? '$_materiCount' : 'Baru',
                                onTap: () => widget.goTo(1),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _MenuCard(
                                gradient: AppTheme.cyanGradient,
                                icon: Icons.assignment_rounded,
                                title: 'Tugas',
                                subtitle: isDosen
                                    ? 'Buat & periksa'
                                    : 'Kerjakan tugas',
                                badge: _tugasAktif > 0
                                    ? '$_tugasAktif aktif'
                                    : null,
                                onTap: () => widget.goTo(2),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // ── Card Absensi ──
                        _AbsensiMenuCard(
                          isDosen: isDosen,
                          sesiAktifCount: _sesiAktif.length,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => isDosen
                                    ? BuatSesiAbsensiScreen(user: widget.user)
                                    : AbsensiScreen(user: widget.user),
                              ),
                            ).then((_) => _loadData());
                          },
                        ),
                      ],
                    ),
                  ),
                ),

                // Progres Belajar
                if (!isDosen)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _sectionTitle('Progres Belajar'),
                          const SizedBox(height: 12),
                          _loading
                              ? const Center(child: CircularProgressIndicator())
                              : Row(children: [
                                  _StatCard(
                                    icon: Icons.local_fire_department_rounded,
                                    value: '7',
                                    label: 'Hari Streak',
                                    color: AppTheme.warning,
                                  ),
                                  const SizedBox(width: 10),
                                  _StatCard(
                                    icon: Icons.star_rounded,
                                    value:
                                        '${(_progressPersen * 1000).round()}',
                                    label: 'Poin',
                                    color: AppTheme.secondary,
                                  ),
                                  const SizedBox(width: 10),
                                  _StatCard(
                                    icon: Icons.check_circle_rounded,
                                    value: '$_tugasSelesai',
                                    label: 'Selesai',
                                    color: AppTheme.success,
                                  ),
                                ]),
                        ],
                      ),
                    ),
                  ),

                // Notif sesi absensi aktif (untuk mahasiswa)
                if (!isDosen && _sesiAktif.isNotEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    sliver: SliverToBoxAdapter(
                      child: _AbsensiBannerCard(
                        sesi: _sesiAktif.first,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  AbsensiScreen(user: widget.user),
                            ),
                          ).then((_) => _loadData());
                        },
                      ),
                    ),
                  ),

                // Deadline Dekat
                if (!isDosen && _tugasDeadlineDekat.isNotEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _sectionTitle('Deadline Dekat'),
                              TextButton(
                                onPressed: () => widget.goTo(2),
                                child: const Text('Lihat semua'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ..._tugasDeadlineDekat.map((t) {
                            final dl =
                                DateTime.tryParse(t.deadline) ?? DateTime.now();
                            final diff =
                                dl.difference(DateTime.now()).inDays;
                            final sudahKumpul = _pengumpulanSaya
                                .any((p) => p.tugasId == t.id);
                            return _DeadlineCard(
                              tugas: t,
                              diff: diff,
                              sudahKumpul: sudahKumpul,
                              onTap: () => widget.goTo(2),
                            );
                          }),
                        ],
                      ),
                    ),
                  ),

                // Sedang Berlangsung (tugas aktif)
                if (!isDosen && _tugasDeadlineDekat.isNotEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _sectionTitle('Sedang Berlangsung'),
                              TextButton(
                                onPressed: () => widget.goTo(2),
                                child: const Text('Lihat semua'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ..._tugasDeadlineDekat.map((t) {
                            final dl =
                                DateTime.tryParse(t.deadline) ?? DateTime.now();
                            final diff =
                                dl.difference(DateTime.now()).inDays;
                            final sudahKumpul = _pengumpulanSaya
                                .any((p) => p.tugasId == t.id);
                            return _ActiveTugasCard(
                              tugas: t,
                              diff: diff,
                              sudahKumpul: sudahKumpul,
                              onTap: () => widget.goTo(2),
                            );
                          }),
                        ],
                      ),
                    ),
                  ),

                // Pencapaian
                if (!isDosen)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _sectionTitle('Pencapaian'),
                          const SizedBox(height: 12),
                          Row(children: [
                            _AchievementCard(
                              icon: Icons.check_circle_rounded,
                              title: 'Pelajar Aktif',
                              subtitle: '7 hari berturut',
                              color: AppTheme.success,
                            ),
                            const SizedBox(width: 10),
                            _AchievementCard(
                              icon: Icons.star_rounded,
                              title: 'Top Performer',
                              subtitle: 'Top 10% poin',
                              color: AppTheme.warning,
                            ),
                            const SizedBox(width: 10),
                            _AchievementCard(
                              icon: Icons.emoji_events_rounded,
                              title: 'Konsisten',
                              subtitle: 'Belajar tiap hari',
                              color: AppTheme.secondary,
                            ),
                          ]),
                        ],
                      ),
                    ),
                  ),

                // Ringkasan dosen
                if (isDosen)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _sectionTitle('Ringkasan Kelas'),
                          const SizedBox(height: 12),
                          Row(children: [
                            _StatCard(
                              icon: Icons.book_rounded,
                              value: '$_materiCount',
                              label: 'Total Materi',
                              color: AppTheme.primary,
                            ),
                            const SizedBox(width: 10),
                            _StatCard(
                              icon: Icons.assignment_rounded,
                              value: '$_tugasAktif',
                              label: 'Tugas Aktif',
                              color: AppTheme.secondary,
                            ),
                            const SizedBox(width: 10),
                            _StatCard(
                              icon: Icons.assignment_late_rounded,
                              value: '$_tugasBelumDikerjakan',
                              label: 'Belum Kumpul',
                              color: AppTheme.warning,
                            ),
                          ]),
                        ],
                      ),
                    ),
                  ),

                const SliverPadding(padding: EdgeInsets.only(bottom: 16)),
              ],
            ),
          ),

          // Panel notifikasi overlay
          if (_showNotifPanel)
            Positioned.fill(
              child: GestureDetector(
                onTap: () => setState(() => _showNotifPanel = false),
                child:
                    Container(color: Colors.black.withValues(alpha: 0.4)),
              ),
            ),
          if (_showNotifPanel)
            Positioned(
              top: MediaQuery.of(context).padding.top + 60,
              right: 12,
              left: 12,
              child: _NotifPanel(
                notifList: _notifList,
                onClose: () => setState(() => _showNotifPanel = false),
                onClear: _clearNotifs,
              ),
            ),
        ],
      ),
    );
  }

  // ─── HEADER DENGAN BACKGROUND GAMBAR GEDUNG ───────────────────────────────
  Widget _buildHeader(bool isDosen) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      height: top + 180, // tinggi header
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Gambar background gedung
          Image.asset(
            'assets/Gedung_kaputama.JPEG',
            fit: BoxFit.cover,
            alignment: Alignment.center,
          ),

          // 2. Overlay gradasi gelap agar teks mudah dibaca
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xCC000000), // atas lebih gelap
                  Color(0x88000000), // tengah sedang
                  Color(0xBB000000), // bawah agak gelap
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),

          // 3. Konten header di atas overlay
          Padding(
            padding: EdgeInsets.fromLTRB(16, top + 16, 16, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Baris atas: badge E-LEARNING + tombol notif
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.35)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                  color: Color(0xFF5DCAA5),
                                  shape: BoxShape.circle)),
                          const SizedBox(width: 6),
                          const Text(
                            'E-LEARNING',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1,
                              shadows: [
                                Shadow(
                                  color: Colors.black54,
                                  blurRadius: 4,
                                  offset: Offset(0, 1),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => setState(
                          () => _showNotifPanel = !_showNotifPanel),
                      child: Stack(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                  color:
                                      Colors.white.withValues(alpha: 0.35)),
                            ),
                            child: const Icon(Icons.notifications_outlined,
                                color: Colors.white, size: 20),
                          ),
                          if (_notifList.isNotEmpty)
                            Positioned(
                              top: 6,
                              right: 6,
                              child: Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: AppTheme.danger,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: Colors.white, width: 1.5),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // Baris bawah: avatar + nama + status
                Row(
                  children: [
                    // Avatar dengan border putih tebal supaya kontras
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: Colors.white.withValues(alpha: 0.25),
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          widget.user.fullName.isNotEmpty
                              ? widget.user.fullName[0].toUpperCase()
                              : '?',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            shadows: [
                              Shadow(
                                color: Colors.black45,
                                blurRadius: 4,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Greeting dengan shadow supaya terbaca di atas gambar
                          Text(
                            '${_greeting()} 👋',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              shadows: [
                                Shadow(
                                  color: Colors.black,
                                  blurRadius: 6,
                                  offset: Offset(0, 1),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 2),
                          // Nama user dengan shadow tebal
                          Text(
                            widget.user.fullName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              shadows: [
                                Shadow(
                                  color: Colors.black,
                                  blurRadius: 8,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 6),
                          // Badge role
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                  color:
                                      Colors.white.withValues(alpha: 0.4)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isDosen
                                      ? Icons.school_rounded
                                      : Icons.menu_book_rounded,
                                  size: 12,
                                  color: const Color(0xFF9FE1CB),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  isDosen
                                      ? 'Dosen Pengajar'
                                      : 'Mahasiswa Aktif',
                                  style: const TextStyle(
                                    color: Color(0xFF9FE1CB),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    shadows: [
                                      Shadow(
                                        color: Colors.black,
                                        blurRadius: 4,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressCard(bool isDosen) {
    final pct = (_progressPersen * 100).round();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.cardShadow,
      ),
      child: _loading
          ? const Center(
              child: Padding(
                  padding: EdgeInsets.all(8),
                  child: CircularProgressIndicator()))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isDosen ? 'Ringkasan Kelas' : 'Progres Minggu Ini',
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary),
                    ),
                    Text(
                      isDosen ? '$_materiCount Materi' : '$pct%',
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primary),
                    ),
                  ],
                ),
                if (!isDosen) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: _progressPersen,
                      minHeight: 8,
                      backgroundColor: AppTheme.border,
                      valueColor:
                          const AlwaysStoppedAnimation(AppTheme.primary),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Kamu sudah menyelesaikan $_tugasSelesai dari ${_materiCount + _tugasAktif} aktivitas',
                    style: const TextStyle(
                        fontSize: 12, color: AppTheme.textSecondary),
                  ),
                ] else ...[
                  const SizedBox(height: 10),
                  Row(children: [
                    _MiniStat(
                        value: '$_materiCount',
                        label: 'Materi',
                        color: AppTheme.primary),
                    const SizedBox(width: 16),
                    _MiniStat(
                        value: '$_tugasAktif',
                        label: 'Tugas Aktif',
                        color: AppTheme.secondary),
                    const SizedBox(width: 16),
                    _MiniStat(
                        value: '$_tugasSelesai',
                        label: 'Pengumpulan',
                        color: AppTheme.success),
                  ]),
                ],
              ],
            ),
    );
  }

  Widget _sectionTitle(String t) => Text(t,
      style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: AppTheme.textPrimary));
}

// ── Absensi Menu Card ──────────────────────────────────
class _AbsensiMenuCard extends StatelessWidget {
  final bool isDosen;
  final int sesiAktifCount;
  final VoidCallback onTap;

  const _AbsensiMenuCard({
    required this.isDosen,
    required this.sesiAktifCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF7C3AED), Color(0xFF9F67F8)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF7C3AED).withOpacity(0.3),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child:
                  const Icon(Icons.fingerprint, color: Colors.white, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Absensi',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isDosen
                        ? 'Buka & kelola sesi absensi'
                        : 'Absen dengan sidik jari',
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 217),
                        fontSize: 12),
                  ),
                ],
              ),
            ),
            if (!isDosen && sesiAktifCount > 0)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 64),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$sesiAktifCount aktif',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            const SizedBox(width: 8),
            const Icon(Icons.arrow_forward_ios_rounded,
                color: Colors.white, size: 16),
          ],
        ),
      ),
    );
  }
}

// ── Absensi Banner (notif sesi aktif) ─────────────────
class _AbsensiBannerCard extends StatelessWidget {
  final SesiAbsensiModel sesi;
  final VoidCallback onTap;

  const _AbsensiBannerCard({required this.sesi, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF7C3AED).withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border:
              Border.all(color: const Color(0xFF7C3AED).withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFF7C3AED).withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.fingerprint,
                  color: Color(0xFF7C3AED), size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '🔔 Sesi Absensi Dibuka!',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF7C3AED),
                    ),
                  ),
                  Text(
                    sesi.mataKuliah,
                    style: const TextStyle(
                        fontSize: 12, color: AppTheme.textSecondary),
                  ),
                ],
              ),
            ),
            const Text(
              'Absen →',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFF7C3AED),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Notif Panel ───────────────────────────────────────
class _NotifPanel extends StatelessWidget {
  final List<Map<String, dynamic>> notifList;
  final VoidCallback onClose;
  final VoidCallback onClear;
  const _NotifPanel(
      {required this.notifList,
      required this.onClose,
      required this.onClear});

  @override
  Widget build(BuildContext context) {
    return Material(
      borderRadius: BorderRadius.circular(16),
      elevation: 8,
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  const Text('Notifikasi',
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary)),
                  const Spacer(),
                  if (notifList.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppTheme.danger.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text('${notifList.length} baru',
                          style: const TextStyle(
                              fontSize: 11,
                              color: AppTheme.danger,
                              fontWeight: FontWeight.w600)),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: onClear,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppTheme.border,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text('Bersihkan',
                            style: TextStyle(
                                fontSize: 11,
                                color: AppTheme.textSecondary,
                                fontWeight: FontWeight.w600)),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  GestureDetector(
                    onTap: onClose,
                    child: const Icon(Icons.close_rounded,
                        size: 20, color: AppTheme.textSecondary),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            if (notifList.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(Icons.notifications_none_rounded,
                        size: 40, color: AppTheme.textTertiary),
                    SizedBox(height: 8),
                    Text('Tidak ada notifikasi',
                        style: TextStyle(
                            color: AppTheme.textSecondary, fontSize: 13)),
                  ],
                ),
              )
            else
              ...notifList.take(5).map((n) => _NotifItem(notif: n)),
          ],
        ),
      ),
    );
  }
}

class _NotifItem extends StatelessWidget {
  final Map<String, dynamic> notif;
  const _NotifItem({required this.notif});

  @override
  Widget build(BuildContext context) {
    final color = notif['color'] as Color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppTheme.border)),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10)),
            child: Icon(notif['icon'] as IconData, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(notif['title'] as String,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary)),
                const SizedBox(height: 2),
                Text(notif['body'] as String,
                    style: const TextStyle(
                        fontSize: 11, color: AppTheme.textSecondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          Text(notif['time'] as String,
              style: const TextStyle(
                  fontSize: 10, color: AppTheme.textTertiary)),
        ],
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  final LinearGradient gradient;
  final IconData icon;
  final String title, subtitle;
  final String? badge;
  final VoidCallback onTap;
  const _MenuCard(
      {required this.gradient,
      required this.icon,
      required this.title,
      required this.subtitle,
      this.badge,
      required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              gradient: gradient,
              borderRadius: BorderRadius.circular(16),
              boxShadow: AppTheme.glowShadow),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(10)),
                      child: Icon(icon, color: Colors.white, size: 20)),
                  if (badge != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(20)),
                      child: Text(badge!,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700)),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Text(title,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 3),
              Text(subtitle,
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 11)),
              const SizedBox(height: 12),
              Row(children: [
                Text('Lihat semua',
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 11,
                        fontWeight: FontWeight.w600)),
                const SizedBox(width: 4),
                Icon(Icons.arrow_forward_rounded,
                    color: Colors.white.withValues(alpha: 0.9), size: 12),
              ]),
            ],
          ),
        ),
      );
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String value, label;
  final Color color;
  const _StatCard(
      {required this.icon,
      required this.value,
      required this.label,
      required this.color});

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: AppTheme.bgCard,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.border)),
          child: Column(children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 8),
            Text(value,
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: color)),
            const SizedBox(height: 2),
            Text(label,
                style: const TextStyle(
                    fontSize: 10, color: AppTheme.textSecondary),
                textAlign: TextAlign.center),
          ]),
        ),
      );
}

class _MiniStat extends StatelessWidget {
  final String value, label;
  final Color color;
  const _MiniStat(
      {required this.value, required this.label, required this.color});

  @override
  Widget build(BuildContext context) => Row(children: [
        Container(
            width: 8,
            height: 8,
            decoration:
                BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text('$value $label',
            style: TextStyle(
                fontSize: 12,
                color: color,
                fontWeight: FontWeight.w600)),
      ]);
}

class _ActiveTugasCard extends StatelessWidget {
  final TugasModel tugas;
  final int diff;
  final bool sudahKumpul;
  final VoidCallback onTap;
  const _ActiveTugasCard(
      {required this.tugas,
      required this.diff,
      required this.sudahKumpul,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = sudahKumpul
        ? AppTheme.success
        : (diff == 0
            ? AppTheme.danger
            : (diff <= 2 ? AppTheme.warning : AppTheme.primary));
    final statusLabel = sudahKumpul
        ? 'Sudah Kumpul'
        : (diff == 0 ? 'Deadline Hari Ini' : '$diff hari lagi');
    final statusIcon = sudahKumpul
        ? Icons.check_circle_rounded
        : (diff == 0 ? Icons.warning_rounded : Icons.schedule_rounded);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.25)),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12)),
              child:
                  Icon(Icons.assignment_rounded, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tugas.judul,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text(tugas.mataKuliah ?? 'Tugas',
                      style: const TextStyle(
                          fontSize: 11, color: AppTheme.textSecondary)),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: sudahKumpul ? 1.0 : 0.0,
                      minHeight: 4,
                      backgroundColor: AppTheme.border,
                      valueColor: AlwaysStoppedAnimation(color),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(children: [
              Icon(statusIcon, color: color, size: 18),
              const SizedBox(height: 4),
              Text(statusLabel,
                  style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: color),
                  textAlign: TextAlign.center),
            ]),
          ],
        ),
      ),
    );
  }
}

class _DeadlineCard extends StatelessWidget {
  final TugasModel tugas;
  final int diff;
  final bool sudahKumpul;
  final VoidCallback onTap;
  const _DeadlineCard(
      {required this.tugas,
      required this.diff,
      required this.sudahKumpul,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = diff == 0
        ? AppTheme.danger
        : (diff <= 2 ? AppTheme.warning : AppTheme.success);
    final label = sudahKumpul
        ? 'Dikerjakan'
        : (diff == 0 ? 'Hari Ini' : '$diff hari lagi');
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.border),
        ),
        child: Row(children: [
          Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10)),
              child:
                  Icon(Icons.assignment_rounded, color: color, size: 20)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tugas.judul,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  Text(tugas.mataKuliah ?? '',
                      style: const TextStyle(
                          fontSize: 11, color: AppTheme.textSecondary)),
                ]),
          ),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: sudahKumpul
                  ? AppTheme.successLight
                  : color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(label,
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: sudahKumpul ? AppTheme.success : color)),
          ),
        ]),
      ),
    );
  }
}

class _AchievementCard extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  final Color color;
  const _AchievementCard(
      {required this.icon,
      required this.title,
      required this.subtitle,
      required this.color});

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: AppTheme.bgCard,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.border)),
          child: Column(children: [
            Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    shape: BoxShape.circle),
                child: Icon(icon, color: color, size: 20)),
            const SizedBox(height: 8),
            Text(title,
                style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary),
                textAlign: TextAlign.center),
            const SizedBox(height: 2),
            Text(subtitle,
                style: const TextStyle(
                    fontSize: 9, color: AppTheme.textSecondary),
                textAlign: TextAlign.center),
          ]),
        ),
      );
}