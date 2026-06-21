// lib/screens/buat_sesi_absensi_screen.dart

import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../models/absensi_model.dart';
import '../services/absensi_service.dart';
import '../services/notification_service.dart';
import '../utils/app_theme.dart';

class BuatSesiAbsensiScreen extends StatefulWidget {
  final UserModel user;
  const BuatSesiAbsensiScreen({super.key, required this.user});

  @override
  State<BuatSesiAbsensiScreen> createState() =>
      _BuatSesiAbsensiScreenState();
}

class _BuatSesiAbsensiScreenState extends State<BuatSesiAbsensiScreen> {
  final _formKey = GlobalKey<FormState>();
  final _mataKuliahCtrl = TextEditingController();
  int _durasiMenit = 15;
  bool _loading = false;

  List<SesiAbsensiModel> _sesiSaya = [];
  bool _loadingSesi = true;

  final Map<String, StreamSubscription> _absensiStreams = {};
  final Map<String, int> _lastCount = {};

  @override
  void initState() {
    super.initState();
    _loadSesi();
  }

  @override
  void dispose() {
    _mataKuliahCtrl.dispose();
    for (final sub in _absensiStreams.values) {
      sub.cancel();
    }
    super.dispose();
  }

  // ── Load sesi milik dosen ────────────────────────────────
  Future<void> _loadSesi() async {
    setState(() => _loadingSesi = true);
    try {
      final sesi = await AbsensiService.getSesiByDosen(widget.user.id);
      debugPrint('===> SESI LOADED: ${sesi.length} dokumen ditemukan');

      if (!mounted) return;
      setState(() {
        _sesiSaya = sesi;
        _loadingSesi = false;
      });

      // FIX: Pasang stream untuk SEMUA sesi (aktif maupun selesai)
      // supaya jumlah hadir selalu tampil meski sesi sudah tutup
      for (final s in sesi) {
        debugPrint('===> MENCOBA PASANG STREAM UNTUK ID: ${s.id}');
        _listenAbsensi(s);
      }
    } catch (e) {
      debugPrint('===> ERROR UTAMA _loadSesi: $e');
      if (!mounted) return;
      setState(() => _loadingSesi = false);
    }
  }

  // ── Stream real-time absensi per sesi ────────────────────
  void _listenAbsensi(SesiAbsensiModel sesi) {
    if (_absensiStreams.containsKey(sesi.id)) {
      debugPrint('STREAM sudah ada: ${sesi.id}');
      return;
    }

    debugPrint('PASANG STREAM sesiId: ${sesi.id}');

    final sub = FirebaseFirestore.instance
        .collection('absensi')
        .where('sesiId', isEqualTo: sesi.id)
        .snapshots()
        .listen((snapshot) async {
      debugPrint(
          'STREAM FIRED sesiId=${sesi.id} docs=${snapshot.docs.length}');
      final count = snapshot.docs.length;
      final prev = _lastCount[sesi.id] ?? 0;

      // FIX: Update _lastCount DULU sebelum setState,
      // supaya UI card langsung baca nilai terbaru
      _lastCount[sesi.id] = count;
      if (mounted) setState(() {});

      // Kirim notifikasi hanya kalau ada absensi baru
      if (count > prev) {
        final newDocs = snapshot.docs.skip(prev).toList();
        for (final doc in newDocs) {
            final absensi = AbsensiModel.fromMap(doc.data());
          debugPrint('ABSENSI BARU: ${absensi.mahasiswaNama}');

          // In-app notif
          final notifs = await NotificationService.loadInAppNotifs();
          notifs.insert(0, {
            'title': '📌 Mahasiswa Absen',
            'body':
                '${absensi.mahasiswaNama} hadir di ${sesi.mataKuliah}',
            'time': DateTime.now().toIso8601String(),
            'type': 'absensi',
          });
          await NotificationService.saveInAppNotifs(notifs);

          // Push notif
          await NotificationService.showAbsensiNotif(
            id: absensi.id.hashCode % 100000,
            title: '📌 Mahasiswa Absen',
            body:
                '${absensi.mahasiswaNama} hadir di ${sesi.mataKuliah}',
            payload: 'absensi_${sesi.id}',
          );
        }
      }
    }, onError: (e) {
      debugPrint('STREAM ERROR: $e');
    });

    _absensiStreams[sesi.id] = sub;
  }

  // ── Buka sesi ────────────────────────────────────────────
  Future<void> _bukaSesi() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    final err = await AbsensiService.bukaSesi(
      dosenId: widget.user.id,
      dosenNama: widget.user.fullName,
      mataKuliah: _mataKuliahCtrl.text.trim(),
      durasiMenit: _durasiMenit,
    );

    setState(() => _loading = false);
    if (!mounted) return;

    if (err == null) {
      _mataKuliahCtrl.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Sesi absensi berhasil dibuka!'),
          backgroundColor: AppTheme.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10)),
        ),
      );
      _loadSesi();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err),
          backgroundColor: AppTheme.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // ── Tutup sesi manual ────────────────────────────────────
  Future<void> _tutupSesi(String sesiId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        title: const Text('Tutup Sesi?'),
        content: const Text(
            'Mahasiswa tidak bisa lagi absen setelah sesi ditutup.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.danger),
            child: const Text('Tutup Sesi',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    await AbsensiService.tutupSesi(sesiId);

    // Batalkan stream sesi yang ditutup
    _absensiStreams[sesiId]?.cancel();
    _absensiStreams.remove(sesiId);
    _lastCount.remove(sesiId);

    if (!mounted) return;
    _loadSesi();
  }

  // ── Lihat daftar hadir (real-time via StreamBuilder) ─────
  void _lihatAbsensi(SesiAbsensiModel sesi) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _AbsensiListSheetRealtime(sesi: sesi),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgPage,
      appBar: AppBar(
        title: const Text('Kelola Absensi'),
        backgroundColor: AppTheme.bgCard,
        foregroundColor: AppTheme.textPrimary,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Form Buat Sesi ──
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.bgCard,
                borderRadius: BorderRadius.circular(20),
                boxShadow: AppTheme.cardShadow,
                border: Border.all(color: AppTheme.border),
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryLight,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                              Icons.add_circle_outline_rounded,
                              color: AppTheme.primary,
                              size: 20),
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'Buka Sesi Absensi',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Mata kuliah
                    TextFormField(
                      controller: _mataKuliahCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nama Mata Kuliah',
                        prefixIcon: Icon(Icons.book_outlined),
                        hintText: 'contoh: Rekayasa Perangkat Lunak',
                      ),
                      validator: (v) => v!.trim().isEmpty
                          ? 'Nama mata kuliah wajib diisi'
                          : null,
                    ),
                    const SizedBox(height: 16),

                    // Durasi
                    const Text(
                      'Durasi Sesi',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [5, 10, 15, 20, 30, 45, 60]
                          .map(
                            (d) => GestureDetector(
                              onTap: () =>
                                  setState(() => _durasiMenit = d),
                              child: AnimatedContainer(
                                duration:
                                    const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 8),
                                decoration: BoxDecoration(
                                  color: _durasiMenit == d
                                      ? AppTheme.primary
                                      : AppTheme.bgSurface,
                                  borderRadius:
                                      BorderRadius.circular(20),
                                  border: Border.all(
                                    color: _durasiMenit == d
                                        ? AppTheme.primary
                                        : AppTheme.border,
                                  ),
                                ),
                                child: Text(
                                  '$d menit',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: _durasiMenit == d
                                        ? Colors.white
                                        : AppTheme.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 20),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _loading ? null : _bukaSesi,
                        icon: _loading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2),
                              )
                            : const Icon(Icons.play_circle_rounded,
                                color: Colors.white),
                        label: Text(
                          _loading
                              ? 'Membuka...'
                              : 'Buka Sesi Absensi',
                          style:
                              const TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // ── Daftar Sesi ──
            const Text(
              'Riwayat Sesi',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 12),

            _loadingSesi
                ? const Center(child: CircularProgressIndicator())
                : _sesiSaya.isEmpty
                    ? Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppTheme.bgCard,
                          borderRadius: BorderRadius.circular(16),
                          border:
                              Border.all(color: AppTheme.border),
                        ),
                        child: const Center(
                          child: Text(
                            'Belum ada sesi absensi',
                            style: TextStyle(
                                color: AppTheme.textTertiary,
                                fontSize: 13),
                          ),
                        ),
                      )
                    : Column(
                        children: _sesiSaya
                            .map((s) => _DosenSesiCard(
                                  sesi: s,
                                  hadirCount:
                                      _lastCount[s.id] ?? 0,
                                  onTutup: () => _tutupSesi(s.id),
                                  onLihat: () => _lihatAbsensi(s),
                                ))
                            .toList(),
                      ),
          ],
        ),
      ),
    );
  }
}

// ── Dosen Sesi Card ────────────────────────────────────────
class _DosenSesiCard extends StatefulWidget {
  final SesiAbsensiModel sesi;
  final int hadirCount;
  final VoidCallback onTutup;
  final VoidCallback onLihat;

  const _DosenSesiCard({
    required this.sesi,
    required this.hadirCount,
    required this.onTutup,
    required this.onLihat,
  });

  @override
  State<_DosenSesiCard> createState() => _DosenSesiCardState();
}

class _DosenSesiCardState extends State<_DosenSesiCard> {
  late Timer _timer;
  late int _sisaDetik;

  @override
  void initState() {
    super.initState();
    _sisaDetik = widget.sesi.sisaDetik;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(
          () => _sisaDetik = (_sisaDetik - 1).clamp(0, 999999));
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  String get _formattedSisa {
    final m = _sisaDetik ~/ 60;
    final s = _sisaDetik % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final isAktif = widget.sesi.isAktif && _sisaDetik > 0;
    final statusColor =
        isAktif ? AppTheme.success : AppTheme.textTertiary;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: isAktif
                ? AppTheme.success.withValues(alpha: 0.3)
                : AppTheme.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.sesi.mataKuliah,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                            color: statusColor,
                            shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        isAktif
                            ? 'Aktif • $_formattedSisa'
                            : 'Selesai',
                        style: TextStyle(
                            fontSize: 12,
                            color: statusColor,
                            fontWeight: FontWeight.w600),
                      ),
                    ]),
                  ],
                ),
              ),
              // Badge jumlah hadir live
              Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryLight,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.people_alt_rounded,
                        size: 13, color: AppTheme.primary),
                    const SizedBox(width: 4),
                    Text(
                      '${widget.hadirCount} hadir',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
              if (isAktif)
                GestureDetector(
                  onTap: widget.onTutup,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppTheme.dangerLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Tutup',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.danger,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: widget.onLihat,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(Icons.people_alt_rounded,
                    size: 16, color: AppTheme.primary),
                SizedBox(width: 6),
                Text(
                  'Lihat Daftar Hadir',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primary,
                  ),
                ),
                SizedBox(width: 4),
                Icon(Icons.arrow_forward_ios_rounded,
                    size: 12, color: AppTheme.primary),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Bottom Sheet Real-time (wrapper StreamBuilder) ────────
// FIX: Menggantikan pemanggilan _lihatAbsensi yang dulu fetch
// sekali, sekarang data update otomatis saat ada absensi baru
class _AbsensiListSheetRealtime extends StatelessWidget {
  final SesiAbsensiModel sesi;
  const _AbsensiListSheetRealtime({required this.sesi});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('absensi')
          .where('sesiId', isEqualTo: sesi.id)
          .snapshots(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 200,
            child: Center(child: CircularProgressIndicator()),
          );
        }

        if (snap.hasError) {
          return SizedBox(
            height: 200,
            child: Center(
              child: Text(
                'Gagal memuat data: ${snap.error}',
                style:
                    const TextStyle(color: AppTheme.textSecondary),
              ),
            ),
          );
        }

        final absensiList = (snap.data?.docs ?? [])
            .map((d) =>
                AbsensiModel.fromMap(d.data() as Map<String, dynamic>))
            .toList();

        // Urutkan berdasarkan waktu absen (ascending)
        absensiList.sort(
            (a, b) => a.waktuAbsen.compareTo(b.waktuAbsen));

        return _AbsensiListSheet(sesi: sesi, absensiList: absensiList);
      },
    );
  }
}

// ── Bottom Sheet Daftar Absensi (tampilan statis) ─────────
class _AbsensiListSheet extends StatelessWidget {
  final SesiAbsensiModel sesi;
  final List<AbsensiModel> absensiList;

  const _AbsensiListSheet(
      {required this.sesi, required this.absensiList});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sesi.mataKuliah,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    Text(
                      '${absensiList.length} mahasiswa hadir',
                      style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.successLight,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${absensiList.length} hadir',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.success,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 8),

          absensiList.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      'Belum ada yang absen',
                      style: TextStyle(
                          color: AppTheme.textTertiary,
                          fontSize: 13),
                    ),
                  ),
                )
              : ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight:
                        MediaQuery.of(context).size.height * 0.5,
                  ),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: absensiList.length,
                    itemBuilder: (_, i) {
                      final a = absensiList[i];
                      final jam =
                          '${a.waktuAbsen.hour.toString().padLeft(2, '0')}:${a.waktuAbsen.minute.toString().padLeft(2, '0')}';
                      return ListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 4),
                        leading: CircleAvatar(
                          backgroundColor: AppTheme.primaryLight,
                          child: Text(
                            a.mahasiswaNama.isNotEmpty
                                ? a.mahasiswaNama[0].toUpperCase()
                                : '?',
                            style: const TextStyle(
                              color: AppTheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        title: Text(
                          a.mahasiswaNama,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          'No. ${i + 1}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textTertiary,
                          ),
                        ),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.successLight,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            jam,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.success,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
        ],
      ),
    );
  }
}