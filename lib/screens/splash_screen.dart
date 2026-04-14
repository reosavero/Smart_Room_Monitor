import 'dart:math';
import 'package:flutter/material.dart';
import '../utils/app_theme.dart';
import 'home_screen.dart';

/// SplashScreen — Layar pembuka animasi Smart Room Monitor.
///
/// Menampilkan:
/// - Logo berputar dengan efek glow
/// - Nama aplikasi dengan animasi fade+slide dari bawah
/// - Progress bar dan tagline
/// - Transisi otomatis ke [HomeScreen] setelah animasi selesai
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  // ─── Controllers ──────────────────────────────────────────────────────────
  late final AnimationController _logoController;
  late final AnimationController _textController;
  late final AnimationController _progressController;
  late final AnimationController _orbController;

  // ─── Animations ───────────────────────────────────────────────────────────
  late final Animation<double> _logoScale;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _logoRotate;
  late final Animation<Offset> _titleSlide;
  late final Animation<double> _titleOpacity;
  late final Animation<Offset> _subtitleSlide;
  late final Animation<double> _subtitleOpacity;
  late final Animation<double> _progressValue;
  late final Animation<double> _orbRotate;

  @override
  void initState() {
    super.initState();

    // ─── Logo spin + scale in ─────────────────────────────────────────────
    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _logoScale = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.elasticOut),
    );
    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _logoController,
        curve: const Interval(0.0, 0.5, curve: Curves.easeIn),
      ),
    );
    _logoRotate = Tween<double>(begin: -0.3, end: 0.0).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.elasticOut),
    );

    // ─── Title + subtitle slide ───────────────────────────────────────────
    _textController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.5),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _textController, curve: Curves.easeOutCubic),
    );
    _titleOpacity = CurvedAnimation(
      parent: _textController,
      curve: Curves.easeIn,
    );
    _subtitleSlide = Tween<Offset>(
      begin: const Offset(0, 0.8),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _textController,
        curve: const Interval(0.2, 1.0, curve: Curves.easeOutCubic),
      ),
    );
    _subtitleOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _textController,
        curve: const Interval(0.2, 1.0, curve: Curves.easeIn),
      ),
    );

    // ─── Progress bar ─────────────────────────────────────────────────────
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _progressValue = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _progressController,
        curve: Curves.easeInOutCubic,
      ),
    );

    // ─── Orbiting particles ───────────────────────────────────────────────
    _orbController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
    _orbRotate = Tween<double>(begin: 0.0, end: 2 * pi).animate(
      CurvedAnimation(parent: _orbController, curve: Curves.linear),
    );

    // ─── Sequence ─────────────────────────────────────────────────────────
    _runSequence();
  }

  Future<void> _runSequence() async {
    // Logo animasi
    await _logoController.forward();

    // Teks muncul
    _textController.forward();

    // Progress bar mulai
    _progressController.forward();

    // Tunggu progress + sedikit buffer
    await Future.delayed(const Duration(milliseconds: 1600));

    // Navigasi ke HomeScreen
    if (mounted) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 600),
          pageBuilder: (_, animation, __) => FadeTransition(
            opacity: animation,
            child: const HomeScreen(),
          ),
        ),
      );
    }
  }

  @override
  void dispose() {
    _logoController.dispose();
    _textController.dispose();
    _progressController.dispose();
    _orbController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // ── Background gradient ─────────────────────────────────────────
          Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -0.3),
                radius: 1.2,
                colors: [
                  Color(0xFF0D2A3A),
                  Color(0xFF0F1923),
                ],
              ),
            ),
          ),

          // ── Ambient glow circles ────────────────────────────────────────
          Positioned(
            top: -80,
            left: -80,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.primary.withValues(alpha: 0.18),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -60,
            right: -60,
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.accentBlue.withValues(alpha: 0.12),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          // ── Main content ────────────────────────────────────────────────
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // ── Logo ──────────────────────────────────────────────────
                AnimatedBuilder(
                  animation: _logoController,
                  builder: (_, __) {
                    return FadeTransition(
                      opacity: _logoOpacity,
                      child: Transform.scale(
                        scale: _logoScale.value,
                        child: Transform.rotate(
                          angle: _logoRotate.value,
                          child: _buildLogo(),
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 36),

                // ── Title ─────────────────────────────────────────────────
                ClipRect(
                  child: SlideTransition(
                    position: _titleSlide,
                    child: FadeTransition(
                      opacity: _titleOpacity,
                      child: const Text(
                        'Smart Room',
                        style: TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.5,
                          height: 1,
                        ),
                      ),
                    ),
                  ),
                ),
                ClipRect(
                  child: SlideTransition(
                    position: _titleSlide,
                    child: FadeTransition(
                      opacity: _titleOpacity,
                      child: ShaderMask(
                        shaderCallback: (bounds) => const LinearGradient(
                          colors: [
                            AppColors.primary,
                            AppColors.accentGreen,
                          ],
                        ).createShader(bounds),
                        child: const Text(
                          'Monitor',
                          style: TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: -0.5,
                            height: 1.1,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                // ── Subtitle ──────────────────────────────────────────────
                ClipRect(
                  child: SlideTransition(
                    position: _subtitleSlide,
                    child: FadeTransition(
                      opacity: _subtitleOpacity,
                      child: const Text(
                        'Pantau ruanganmu secara real-time',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textHint,
                          fontWeight: FontWeight.w400,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 56),

                // ── Progress bar ──────────────────────────────────────────
                FadeTransition(
                  opacity: _subtitleOpacity,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 60),
                    child: AnimatedBuilder(
                      animation: _progressValue,
                      builder: (_, __) {
                        return Column(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(100),
                              child: Stack(
                                children: [
                                  Container(
                                    height: 3,
                                    color: AppColors.surfaceVariant,
                                  ),
                                  FractionallySizedBox(
                                    widthFactor: _progressValue.value,
                                    child: Container(
                                      height: 3,
                                      decoration: const BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            AppColors.primary,
                                            AppColors.accentGreen,
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _progressValue.value < 0.4
                                  ? 'Memuat konfigurasi...'
                                  : _progressValue.value < 0.8
                                      ? 'Menghubungkan ke API...'
                                      : 'Siap!',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textHint,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Orbiting dot decoration ─────────────────────────────────────
          AnimatedBuilder(
            animation: _orbRotate,
            builder: (_, __) {
              return _OrbWidget(angle: _orbRotate.value);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Outer glow ring
        Container(
          width: 130,
          height: 130,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                AppColors.primary.withValues(alpha: 0.25),
                Colors.transparent,
              ],
            ),
          ),
        ),
        // Middle ring
        Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.4),
              width: 1.5,
            ),
          ),
        ),
        // Inner container
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF1A4A5A),
                AppColors.primary,
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.5),
                blurRadius: 30,
                spreadRadius: 5,
              ),
            ],
          ),
          child: const Icon(
            Icons.sensors_rounded,
            color: Colors.white,
            size: 38,
          ),
        ),
      ],
    );
  }
}

/// Widget partikel yang berputar di sekitar logo.
class _OrbWidget extends StatelessWidget {
  final double angle;
  const _OrbWidget({required this.angle});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final cx = size.width / 2;
    final cy = size.height / 2 - 80;
    const radius = 90.0;

    // Tiga titik partikel dengan offset sudut
    final dots = [
      _buildDot(cx, cy, radius, angle, AppColors.accentGreen, 6),
      _buildDot(cx, cy, radius * 0.75, angle + 2.1, AppColors.accentBlue, 4),
      _buildDot(
        cx,
        cy,
        radius * 1.2,
        angle + 4.2,
        AppColors.accentOrange,
        5,
      ),
    ];

    return Stack(children: dots);
  }

  Widget _buildDot(
    double cx,
    double cy,
    double r,
    double a,
    Color color,
    double size,
  ) {
    final x = cx + r * cos(a);
    final y = cy + r * sin(a);
    return Positioned(
      left: x - size / 2,
      top: y - size / 2,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.5),
              blurRadius: 6,
            ),
          ],
        ),
      ),
    );
  }
}
