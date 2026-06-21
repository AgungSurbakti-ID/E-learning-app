// lib/screens/login_screen.dart
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../services/store.dart';
import '../utils/app_theme.dart';
import 'register_screen.dart';
import 'home_screen.dart';
import 'admin_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _un = TextEditingController();
  final _pw = TextEditingController();

  bool _loading = false;
  bool _hide = true;

  // ── Animasi controllers ──────────────────────────────────
  late AnimationController _bgCtrl;      // rotasi lingkaran BG
  late AnimationController _entryCtrl;   // slide-up entry
  late AnimationController _logoCtrl;    // pulse logo
  late AnimationController _btnCtrl;     // scale tombol saat tap

  late Animation<double> _bgRotate;
  late Animation<double> _fadeIn;
  late Animation<Offset> _slideUp;
  late Animation<double> _logoScale;
  late Animation<double> _btnScale;

  @override
  void initState() {
    super.initState();

    // BG rotate — infinite slow spin
    _bgCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();
    _bgRotate = Tween<double>(begin: 0, end: 2 * math.pi).animate(_bgCtrl);

    // Entry slide-up + fade
    _entryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _fadeIn = CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOut);
    _slideUp = Tween<Offset>(
      begin: const Offset(0, 0.12),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOutCubic));

    // Logo pulse
    _logoCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _logoScale = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _logoCtrl, curve: Curves.easeInOut),
    );

    // Button press scale
    _btnCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      lowerBound: 0.95,
      upperBound: 1.0,
    )..value = 1.0;
    _btnScale = _btnCtrl;

    // Mulai animasi entry
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) _entryCtrl.forward();
    });
  }

  @override
  void dispose() {
    _bgCtrl.dispose();
    _entryCtrl.dispose();
    _logoCtrl.dispose();
    _btnCtrl.dispose();
    _un.dispose();
    _pw.dispose();
    super.dispose();
  }

  // ── Login ────────────────────────────────────────────────
  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    // Animasi tombol
    await _btnCtrl.reverse();
    await _btnCtrl.forward();

    setState(() => _loading = true);
    final err = await Store.loginWithMessage(_un.text.trim(), _pw.text);
    setState(() => _loading = false);
    if (!mounted) return;

    if (err == null) {
      _navigateAfterLogin();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(err),
        backgroundColor: AppTheme.danger,
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ));
    }
  }

  Future<void> _navigateAfterLogin() async {
    final currentUser = await Store.getCurrentUser();
    if (!mounted || currentUser == null) return;

    if (currentUser.role == 'admin') {
      Navigator.pushReplacement(context,
          MaterialPageRoute(builder: (_) => const AdminScreen()));
    } else {
      Navigator.pushReplacement(context,
          MaterialPageRoute(
              builder: (_) => HomeScreen(user: currentUser)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: const Color(0xFF0F766E),
      body: Stack(
        children: [
          // ── Background animasi lingkaran ──
          _buildAnimatedBg(size),

          // ── Konten utama ──
          SafeArea(
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: SizedBox(
                height: size.height -
                    MediaQuery.of(context).padding.top,
                child: Column(
                  children: [
                    // ── Hero section ──
                    Expanded(
                      flex: 4,
                      child: _buildHero(),
                    ),

                    // ── Form card ──
                    Expanded(
                      flex: 7,
                      child: FadeTransition(
                        opacity: _fadeIn,
                        child: SlideTransition(
                          position: _slideUp,
                          child: _buildFormCard(size),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Background dekoratif ─────────────────────────────────
  Widget _buildAnimatedBg(Size size) {
    return AnimatedBuilder(
      animation: _bgRotate,
      builder: (_, __) {
        return Stack(
          children: [
            // Gradient dasar
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF0D5E57), Color(0xFF0F766E),
                      Color(0xFF115E59)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
            // Lingkaran besar kiri atas
            Positioned(
              top: -80,
              left: -80,
              child: Transform.rotate(
                angle: _bgRotate.value,
                child: Container(
                  width: 280,
                  height: 280,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.06),
                      width: 40,
                    ),
                  ),
                ),
              ),
            ),
            // Lingkaran kecil kanan atas
            Positioned(
              top: 60,
              right: -50,
              child: Transform.rotate(
                angle: -_bgRotate.value * 0.7,
                child: Container(
                  width: 160,
                  height: 160,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.05),
                      width: 25,
                    ),
                  ),
                ),
              ),
            ),
            // Titik kecil dekoratif
            Positioned(
              top: size.height * 0.18,
              left: 40,
              child: _dot(6, 0.15),
            ),
            Positioned(
              top: size.height * 0.12,
              right: 80,
              child: _dot(4, 0.12),
            ),
            Positioned(
              top: size.height * 0.25,
              right: 30,
              child: _dot(8, 0.1),
            ),
          ],
        );
      },
    );
  }

  Widget _dot(double size, double opacity) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: opacity),
        ),
      );

  // ── Hero / Logo ──────────────────────────────────────────
  Widget _buildHero() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Logo dengan animasi pulse
        ScaleTransition(
          scale: _logoScale,
          child: Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                  color: Colors.white.withValues(alpha: 0.25), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: const Icon(Icons.school_rounded,
                size: 44, color: Colors.white),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'E-learning 4SI-C',
          style: TextStyle(
            fontFamily: 'Milkshake',
            color: Colors.white,
            fontSize: 30,
            fontWeight: FontWeight.w400,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Text(
            'Platform Belajar Digital',
            style: TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  // ── Form Card ────────────────────────────────────────────
  Widget _buildFormCard(Size size) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Color(0xFFF8FAFC),
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(28, 32, 28, 24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Judul
              Row(
                children: [
                  Container(
                    width: 4,
                    height: 28,
                    decoration: BoxDecoration(
                      color: AppTheme.primary,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'Selamat Datang',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text('👋', style: TextStyle(fontSize: 22)),
                ],
              ),
              const SizedBox(height: 6),
              const Padding(
                padding: EdgeInsets.only(left: 14),
                child: Text(
                  'Masuk untuk melanjutkan pembelajaran',
                  style: TextStyle(
                      fontSize: 13, color: AppTheme.textSecondary),
                ),
              ),
              const SizedBox(height: 28),

              // ── Input NPM/NIDN ──
              _buildInputLabel('NPM / NIDN'),
              const SizedBox(height: 6),
              TextFormField(
                controller: _un,
                keyboardType: TextInputType.text,
                decoration: InputDecoration(
                  hintText: 'Masukkan NPM atau NIDN',
                  prefixIcon: Container(
                    margin: const EdgeInsets.all(10),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.person_rounded,
                        color: AppTheme.primary, size: 18),
                  ),
                ),
                validator: (v) =>
                    v!.isEmpty ? 'NPM/NIDN wajib diisi' : null,
              ),
              const SizedBox(height: 18),

              // ── Input Password ──
              _buildInputLabel('Password'),
              const SizedBox(height: 6),
              TextFormField(
                controller: _pw,
                obscureText: _hide,
                decoration: InputDecoration(
                  hintText: 'Masukkan password',
                  prefixIcon: Container(
                    margin: const EdgeInsets.all(10),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.lock_rounded,
                        color: AppTheme.primary, size: 18),
                  ),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _hide
                          ? Icons.visibility_off_rounded
                          : Icons.visibility_rounded,
                      size: 20,
                      color: AppTheme.textTertiary,
                    ),
                    onPressed: () => setState(() => _hide = !_hide),
                  ),
                ),
                validator: (v) =>
                    v!.isEmpty ? 'Password wajib diisi' : null,
              ),

              // Lupa password
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () {},
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 4, vertical: 8),
                  ),
                  child: const Text(
                    'Lupa Password?',
                    style: TextStyle(
                        color: AppTheme.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(height: 4),

              // ── Tombol Masuk ──
              ScaleTransition(
                scale: _btnScale,
                child: SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _login,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primary,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                    child: _loading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2.5),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Text(
                                'Masuk',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              SizedBox(width: 8),
                              Icon(Icons.arrow_forward_rounded,
                                  color: Colors.white, size: 18),
                            ],
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // ── Daftar ──
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Belum punya akun? ',
                    style: TextStyle(
                        color: AppTheme.textSecondary, fontSize: 13),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      PageRouteBuilder(
                        pageBuilder: (_, a, __) =>
                            const RegisterScreen(),
                        transitionsBuilder: (_, anim, __, child) =>
                            FadeTransition(opacity: anim, child: child),
                        transitionDuration:
                            const Duration(milliseconds: 300),
                      ),
                    ),
                    child: const Text(
                      'Daftar Sekarang',
                      style: TextStyle(
                        color: AppTheme.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInputLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppTheme.textPrimary,
      ),
    );
  }
}