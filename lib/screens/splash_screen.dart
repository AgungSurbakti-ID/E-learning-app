// lib/screens/splash_screen.dart
//
// Taruh file ini di: lib/screens/splash_screen.dart
// (BUKAN lib/utils/)

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/store.dart';
import '../screens/login_screen.dart';
import '../screens/home_screen.dart';

// ─────────────────────────────────────────────
// Entry point widget
// ─────────────────────────────────────────────
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  // ── Controllers ──────────────────────────────
  late final AnimationController _bgCtrl;
  late final AnimationController _logoCtrl;
  late final AnimationController _textCtrl;
  late final AnimationController _progressCtrl;
  late final AnimationController _orbitCtrl;
  late final AnimationController _pulseCtrl;

  // ── Animations ───────────────────────────────
  late final Animation<double> _logoScale;
  late final Animation<double> _logoFade;
  late final Animation<double> _logoSlide;
  late final Animation<double> _titleFade;
  late final Animation<double> _titleSlide;
  late final Animation<double> _subtitleFade;
  late final Animation<double> _progressValue;
  late final Animation<double> _pulse;

  @override
  void initState() {
    super.initState();

    _bgCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);

    _logoCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _logoScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _logoCtrl, curve: Curves.elasticOut),
    );
    _logoFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
          parent: _logoCtrl,
          curve: const Interval(0.0, 0.5, curve: Curves.easeIn)),
    );
    _logoSlide = Tween<double>(begin: 40.0, end: 0.0).animate(
      CurvedAnimation(parent: _logoCtrl, curve: Curves.easeOutCubic),
    );

    _textCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _titleFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
          parent: _textCtrl,
          curve: const Interval(0.0, 0.6, curve: Curves.easeOut)),
    );
    _titleSlide = Tween<double>(begin: 24.0, end: 0.0).animate(
      CurvedAnimation(parent: _textCtrl, curve: Curves.easeOutCubic),
    );
    _subtitleFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
          parent: _textCtrl,
          curve: const Interval(0.4, 1.0, curve: Curves.easeOut)),
    );

    _progressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _progressValue = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _progressCtrl, curve: Curves.easeInOutCubic),
    );

    _orbitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _pulse = Tween<double>(begin: 0.8, end: 1.15).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );

    _runSequence();
  }

  Future<void> _runSequence() async {
    await Future.delayed(const Duration(milliseconds: 200));
    _logoCtrl.forward();

    await Future.delayed(const Duration(milliseconds: 600));
    _textCtrl.forward();

    await Future.delayed(const Duration(milliseconds: 400));
    _progressCtrl.forward();

    await Future.delayed(const Duration(milliseconds: 1600));
    _navigate();
  }

  Future<void> _navigate() async {
    final user = await Store.getCurrentUser();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, a, __) =>
            user != null ? HomeScreen(user: user) : const LoginScreen(),
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
        transitionDuration: const Duration(milliseconds: 500),
      ),
    );
  }

  @override
  void dispose() {
    _bgCtrl.dispose();
    _logoCtrl.dispose();
    _textCtrl.dispose();
    _progressCtrl.dispose();
    _orbitCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBuilder(
        animation: Listenable.merge([
          _bgCtrl, _logoCtrl, _textCtrl,
          _progressCtrl, _orbitCtrl, _pulseCtrl,
        ]),
        builder: (context, _) {
          return Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.lerp(
                    const Color(0xFF0D5E57),
                    const Color(0xFF134E4A),
                    _bgCtrl.value,
                  )!,
                  Color.lerp(
                    const Color(0xFF0F766E),
                    const Color(0xFF0D9488),
                    _bgCtrl.value,
                  )!,
                  Color.lerp(
                    const Color(0xFF0891B2),
                    const Color(0xFF0E7490),
                    _bgCtrl.value,
                  )!,
                ],
                stops: const [0.0, 0.55, 1.0],
              ),
            ),
            child: Stack(
              children: [
                _BackgroundDecor(bgAnim: _bgCtrl),
                _OrbitingParticles(orbitAnim: _orbitCtrl),
                SafeArea(
                  child: Column(
                    children: [
                      const Spacer(flex: 3),
                      Transform.translate(
                        offset: Offset(0, _logoSlide.value),
                        child: Opacity(
                          opacity: _logoFade.value,
                          child: ScaleTransition(
                            scale: _logoScale,
                            child: _LogoWidget(pulseAnim: _pulse),
                          ),
                        ),
                      ),
                      const SizedBox(height: 36),
                      Transform.translate(
                        offset: Offset(0, _titleSlide.value),
                        child: Opacity(
                          opacity: _titleFade.value,
                          child: Column(
                            children: [
                              const Text(
                                'E-Learning',
                                style: TextStyle(
                                  fontFamily: 'Milkshake',
                                  color: Colors.white,
                                  fontSize: 44,
                                  fontWeight: FontWeight.w400,
                                  letterSpacing: 0.5,
                                  height: 1.1,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Opacity(
                                opacity: _subtitleFade.value,
                                child: Text(
                                  'STMIK Kaputama Binjai',
                                  style: GoogleFonts.poppins(
                                    color: Colors.white
                                        .withValues(alpha: 0.75),
                                    fontSize: 14,
                                    fontWeight: FontWeight.w400,
                                    letterSpacing: 2.0,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Spacer(flex: 2),
                      Opacity(
                        opacity: _progressCtrl.value > 0 ? 1.0 : 0.0,
                        child: _AnimatedProgressBar(value: _progressValue.value),
                      ),
                      const SizedBox(height: 32),
                      Opacity(
                        opacity: _subtitleFade.value * 0.6,
                        child: Text(
                          'Version 1.0.0',
                          style: GoogleFonts.poppins(
                            color: Colors.white.withValues(alpha: 0.45),
                            fontSize: 11,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Logo widget with glow ring
// ─────────────────────────────────────────────
class _LogoWidget extends StatelessWidget {
  final Animation<double> pulseAnim;
  const _LogoWidget({required this.pulseAnim});

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Transform.scale(
          scale: pulseAnim.value,
          child: Container(
            width: 140,
            height: 140,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.12),
                width: 1.5,
              ),
            ),
          ),
        ),
        Container(
          width: 118,
          height: 118,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.08),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.20),
              width: 1,
            ),
          ),
        ),
        Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.15),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.35),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F766E).withValues(alpha: 0.4),
                blurRadius: 30,
                spreadRadius: 8,
              ),
              BoxShadow(
                color: Colors.white.withValues(alpha: 0.10),
                blurRadius: 12,
              ),
            ],
          ),
          child: ClipOval(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Image.asset(
                'assets/logo_kaputama.png',
                fit: BoxFit.contain,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────
// Animated progress bar with shimmer
// ─────────────────────────────────────────────
class _AnimatedProgressBar extends StatelessWidget {
  final double value;
  const _AnimatedProgressBar({required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 48),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(100),
            child: Stack(
              children: [
                Container(
                  height: 3,
                  width: double.infinity,
                  color: Colors.white.withValues(alpha: 0.15),
                ),
                FractionallySizedBox(
                  widthFactor: value,
                  child: Container(
                    height: 3,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(100),
                      gradient: const LinearGradient(
                        colors: [Color(0xFF5EEAD4), Colors.white],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.white.withValues(alpha: 0.6),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _loadingLabel(value),
            style: GoogleFonts.poppins(
              color: Colors.white.withValues(alpha: 0.55),
              fontSize: 11,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  String _loadingLabel(double v) {
    if (v < 0.35) return 'Memuat sumber daya...';
    if (v < 0.70) return 'Menyiapkan konten...';
    if (v < 0.95) return 'Hampir selesai...';
    return 'Selamat datang!';
  }
}

// ─────────────────────────────────────────────
// Orbiting particle dots
// ─────────────────────────────────────────────
class _OrbitingParticles extends StatelessWidget {
  final Animation<double> orbitAnim;
  const _OrbitingParticles({required this.orbitAnim});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final cx = size.width / 2;
    final cy = size.height / 2;

    const particles = [
      _Particle(radius: 130, speed: 1.0,  dotSize: 5, opacity: 0.35, offset: 0.0),
      _Particle(radius: 160, speed: 0.65, dotSize: 3, opacity: 0.20, offset: 0.33),
      _Particle(radius: 100, speed: 1.40, dotSize: 4, opacity: 0.25, offset: 0.66),
      _Particle(radius: 200, speed: 0.45, dotSize: 6, opacity: 0.15, offset: 0.10),
      _Particle(radius: 80,  speed: 1.80, dotSize: 3, opacity: 0.30, offset: 0.50),
    ];

    return Stack(
      children: particles.map((p) {
        final angle = (orbitAnim.value * p.speed * 2 * math.pi) +
            (p.offset * 2 * math.pi);
        final dx = cx + p.radius * math.cos(angle) - p.dotSize / 2;
        final dy = cy + p.radius * math.sin(angle) - p.dotSize / 2;
        return Positioned(
          left: dx,
          top: dy,
          child: Container(
            width: p.dotSize,
            height: p.dotSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: p.opacity),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _Particle {
  final double radius;
  final double speed;
  final double dotSize;
  final double opacity;
  final double offset;
  const _Particle({
    required this.radius,
    required this.speed,
    required this.dotSize,
    required this.opacity,
    required this.offset,
  });
}

// ─────────────────────────────────────────────
// Decorative background blobs
// ─────────────────────────────────────────────
class _BackgroundDecor extends StatelessWidget {
  final Animation<double> bgAnim;
  const _BackgroundDecor({required this.bgAnim});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Stack(
      children: [
        Positioned(
          top: -size.height * 0.12,
          right: -size.width * 0.20,
          child: Container(
            width: size.width * 0.65,
            height: size.width * 0.65,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white
                  .withValues(alpha: 0.04 + bgAnim.value * 0.03),
            ),
          ),
        ),
        Positioned(
          bottom: -size.height * 0.10,
          left: -size.width * 0.25,
          child: Container(
            width: size.width * 0.75,
            height: size.width * 0.75,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white
                  .withValues(alpha: 0.03 + bgAnim.value * 0.02),
            ),
          ),
        ),
        Center(
          child: Container(
            width: size.width * 0.85,
            height: size.width * 0.85,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.04),
                width: 1,
              ),
            ),
          ),
        ),
      ],
    );
  }
}