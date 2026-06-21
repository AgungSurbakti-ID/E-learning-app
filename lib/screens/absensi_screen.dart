// lib/screens/absensi_screen.dart

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import '../models/user_model.dart';
import '../models/absensi_model.dart';
import '../services/absensi_service.dart';
import '../utils/app_theme.dart';

class AbsensiScreen extends StatefulWidget {
  final UserModel user;
  const AbsensiScreen({super.key, required this.user});

  @override
  State<AbsensiScreen> createState() => _AbsensiScreenState();
}

class _AbsensiScreenState extends State<AbsensiScreen> {
  final _auth = LocalAuthentication();

  List<SesiAbsensiModel> _sesiAktif = [];
  bool _loading = true;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    _loadSesi();
  }

  Future<void> _loadSesi() async {
    setState(() => _loading = true);
    try {
      final sesi = await AbsensiService.getSesiAktif();
      if (!mounted) return;
      setState(() {
        _sesiAktif = sesi;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMsg = 'Gagal memuat sesi: $e';
        _loading = false;
      });
    }
  }

  Future<void> _absen(SesiAbsensiModel sesi) async {
    // 1. Cek apakah sudah absen
    final sudah = await AbsensiService.sudahAbsen(
        sesi.id, widget.user.id);
    if (!mounted) return;
    if (sudah) {
      _showResult(
        success: false,
        message: 'Kamu sudah absen di sesi ini.',
        icon: Icons.info_rounded,
        color: AppTheme.warning,
      );
      return;
    }

    // 2. Cek biometrik tersedia
    final canCheck = await _auth.canCheckBiometrics;
    final isDeviceSupported = await _auth.isDeviceSupported();
    if (!mounted) return;

    if (!canCheck || !isDeviceSupported) {
      _showResult(
        success: false,
        message: 'Perangkat tidak mendukung sidik jari.',
        icon: Icons.fingerprint,
        color: AppTheme.danger,
      );
      return;
    }

    // 3. Autentikasi sidik jari
    try {
      final authenticated = await _auth.authenticate(
        localizedReason: 'Verifikasi sidik jari untuk absen ${sesi.mataKuliah}',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );

      if (!mounted) return;
      if (!authenticated) {
        _showResult(
          success: false,
          message: 'Verifikasi sidik jari gagal.',
          icon: Icons.fingerprint,
          color: AppTheme.danger,
        );
        return;
      }
    } catch (e) {
      if (!mounted) return;
      _showResult(
        success: false,
        message: 'Error biometrik: $e',
        icon: Icons.error_rounded,
        color: AppTheme.danger,
      );
      return;
    }

    // 4. Submit absensi ke Firestore
    final err = await AbsensiService.submitAbsensi(
      sesiId: sesi.id,
      mahasiswaId: widget.user.id,
      mahasiswaNama: widget.user.fullName,
      mataKuliah: sesi.mataKuliah,
    );

    if (!mounted) return;
    if (err == null) {
      _showResult(
        success: true,
        message: 'Absensi berhasil!\n${sesi.mataKuliah}',
        icon: Icons.check_circle_rounded,
        color: AppTheme.success,
      );
      _loadSesi(); // refresh
    } else {
      _showResult(
        success: false,
        message: err,
        icon: Icons.error_rounded,
        color: AppTheme.danger,
      );
    }
  }

  void _showResult({
    required bool success,
    required String message,
    required IconData icon,
    required Color color,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ResultDialog(
        success: success,
        message: message,
        icon: icon,
        color: color,
      ),
    );
  }

  String _formatSisa(SesiAbsensiModel sesi) {
    final sisa = sesi.sisaDetik;
    final m = sisa ~/ 60;
    final s = sisa % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgPage,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Absensi',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _loading
                        ? 'Memuat sesi...'
                        : '${_sesiAktif.length} sesi aktif tersedia',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ── Body ──
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(
                          color: AppTheme.primary))
                  : _errorMsg != null
                      ? _buildError()
                      : _sesiAktif.isEmpty
                          ? _buildEmpty()
                          : RefreshIndicator(
                              onRefresh: _loadSesi,
                              color: AppTheme.primary,
                              child: ListView.builder(
                                padding: const EdgeInsets.fromLTRB(
                                    16, 0, 16, 24),
                                itemCount: _sesiAktif.length,
                                itemBuilder: (_, i) =>
                                    _SesiCard(
                                  sesi: _sesiAktif[i],
                                  onAbsen: () =>
                                      _absen(_sesiAktif[i]),
                                  formatSisa: _formatSisa,
                                ),
                              ),
                            ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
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
              child: const Icon(Icons.fingerprint,
                  color: AppTheme.primary, size: 40),
            ),
            const SizedBox(height: 16),
            const Text(
              'Tidak Ada Sesi Aktif',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Belum ada sesi absensi yang dibuka oleh dosen.',
              style: TextStyle(
                  fontSize: 13, color: AppTheme.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            TextButton.icon(
              onPressed: _loadSesi,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Refresh'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline_rounded,
              color: AppTheme.danger, size: 48),
          const SizedBox(height: 12),
          Text(_errorMsg!,
              style: const TextStyle(color: AppTheme.textSecondary),
              textAlign: TextAlign.center),
          const SizedBox(height: 16),
          ElevatedButton(
              onPressed: _loadSesi, child: const Text('Coba Lagi')),
        ],
      ),
    );
  }
}

// ── Sesi Card ──────────────────────────────────────────
class _SesiCard extends StatefulWidget {
  final SesiAbsensiModel sesi;
  final VoidCallback onAbsen;
  final String Function(SesiAbsensiModel) formatSisa;

  const _SesiCard({
    required this.sesi,
    required this.onAbsen,
    required this.formatSisa,
  });

  @override
  State<_SesiCard> createState() => _SesiCardState();
}

class _SesiCardState extends State<_SesiCard> {
  late Timer _timer;
  late int _sisaDetik;

  @override
  void initState() {
    super.initState();
    _sisaDetik = widget.sesi.sisaDetik;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _sisaDetik = (_sisaDetik - 1).clamp(0, 999999);
      });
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
    final isHabis = _sisaDetik <= 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: isHabis ? AppTheme.border : AppTheme.primary.withOpacity(0.2)),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        children: [
          // ── Top: info sesi ──
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: isHabis
                  ? LinearGradient(
                      colors: [AppTheme.bgSurface, AppTheme.bgSurface])
                  : const LinearGradient(
                      colors: [Color(0xFF0F766E), Color(0xFF0D9488)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isHabis
                        ? AppTheme.border
                        : Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.class_rounded,
                    color: isHabis ? AppTheme.textTertiary : Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.sesi.mataKuliah,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: isHabis
                              ? AppTheme.textPrimary
                              : Colors.white,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Oleh: ${widget.sesi.dosenNama}',
                        style: TextStyle(
                          fontSize: 12,
                          color: isHabis
                              ? AppTheme.textSecondary
                              : Colors.white.withOpacity(0.85),
                        ),
                      ),
                    ],
                  ),
                ),
                // Timer countdown
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: isHabis
                        ? AppTheme.border
                        : Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    isHabis ? 'Selesai' : _formattedSisa,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: isHabis ? AppTheme.textTertiary : Colors.white,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Bottom: tombol absen ──
          Padding(
            padding: const EdgeInsets.all(16),
            child: isHabis
                ? Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: AppTheme.bgSurface,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Center(
                      child: Text(
                        'Sesi Sudah Berakhir',
                        style: TextStyle(
                          color: AppTheme.textTertiary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  )
                : SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: widget.onAbsen,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                        padding:
                            const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.fingerprint,
                          color: Colors.white, size: 22),
                      label: const Text(
                        'Absen dengan Sidik Jari',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

// ── Result Dialog ──────────────────────────────────────
class _ResultDialog extends StatelessWidget {
  final bool success;
  final String message;
  final IconData icon;
  final Color color;

  const _ResultDialog({
    required this.success,
    required this.message,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 36),
            ),
            const SizedBox(height: 20),
            Text(
              success ? 'Berhasil!' : 'Gagal',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: color,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('OK',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}