import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'beranda_screen.dart';
import 'core/api_service.dart';
import 'onboarding_screen.dart';

class SplashScreen extends StatefulWidget {
  final Future<bool> Function()? sessionRestorer;
  final WidgetBuilder? berandaBuilder;

  const SplashScreen({
    super.key,
    this.sessionRestorer,
    this.berandaBuilder,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  Timer? _timer;
  bool _hasNavigated = false;
  bool _sessionRestored = false;
  bool _sessionCheckDone = false;
  late Future<bool> _sessionFuture;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeIn),
    );

    _controller.forward();

    final restorer = widget.sessionRestorer ?? ApiService.restoreSession;
    _sessionFuture = restorer().then((ok) {
      _sessionRestored = ok;
      _sessionCheckDone = true;
      return ok;
    }).catchError((_) {
      _sessionRestored = false;
      _sessionCheckDone = true;
      return false;
    });

    // Berpindah otomatis ke Beranda (jika sesi tersimpan) atau Onboarding setelah 3 detik
    _timer = Timer(const Duration(milliseconds: 3000), _goToNextScreen);
  }

  void _goToNextScreen() {
    if (_hasNavigated || !mounted) return;
    _hasNavigated = true;
    _timer?.cancel();

    if (_sessionCheckDone) {
      _pushNext(_sessionRestored);
      return;
    }

    _awaitSessionAndPush();
  }

  Future<void> _awaitSessionAndPush() async {
    var isLoggedIn = false;
    try {
      isLoggedIn = await _sessionFuture.timeout(
        const Duration(milliseconds: 1500),
        onTimeout: () => false,
      );
    } catch (_) {
      isLoggedIn = false;
    }
    if (!mounted) return;
    _pushNext(isLoggedIn);
  }

  void _pushNext(bool isLoggedIn) {
    final Widget targetScreen = isLoggedIn
        ? (widget.berandaBuilder?.call(context) ?? const BerandaScreen())
        : const OnboardingScreen();

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (_, __, ___) => targetScreen,
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: const Color(0xFF9867C5), // Warna solid Figma Splash Screen
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _goToNextScreen, // Memungkinkan dosen atau mahasiswa mengetuk layar untuk langsung lanjut tanpa menunggu
        child: SizedBox(
          width: size.width,
          height: size.height,
          child: FittedBox(
            fit: BoxFit.fill,
            alignment: Alignment.center,
            child: SizedBox(
              // Kanvas presisi 1:1 Figma (393 x 852)
              width: 393,
              height: 852,
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Image.asset(
                      'assets/images/splash_bg.png',
                      width: 393,
                      height: 852,
                      fit: BoxFit.fill,
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          'assets/images/logo_transparent.png',
                          width: 62,
                          height: 62,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'xema',
                          style: GoogleFonts.poppins(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            height: 1.0,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
