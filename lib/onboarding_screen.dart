import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'core/xema_hover_scale.dart';
import 'core/xema_motion.dart';
import 'signup_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _starsController;

  @override
  void initState() {
    super.initState();
    _starsController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _starsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Background warna ungu gelap resmi Figma #1C0823
    return Scaffold(
      backgroundColor: const Color(0xFF1C0823),
      body: Center(
        child: FittedBox(
          fit: BoxFit.contain,
          alignment: Alignment.center,
          child: SizedBox(
            // Mengunci kanvas presisi 100% Figma node #19:4 (393 x 852)
            width: 393,
            height: 852,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // =========================================================
                // 1. ELEMEN BINTANG LATAR BELAKANG BERKEDIP LEMBUT
                // =========================================================
                Positioned(
                  left: 0,
                  top: 0,
                  width: 393,
                  height: 852,
                  child: AnimatedBuilder(
                    animation: _starsController,
                    builder: (context, child) {
                      return Transform.scale(
                        scale: 0.98 + (_starsController.value * 0.04),
                        child: Opacity(
                          opacity: 0.58 + (_starsController.value * 0.42),
                          child: child,
                        ),
                      );
                    },
                    child: Image.asset(
                      'assets/images/stars.png',
                      fit: BoxFit.fill,
                      errorBuilder: (context, error, stackTrace) =>
                          const SizedBox(),
                    ),
                  ),
                ),

                // =========================================================
                // 2. ILUSTRASI UTAMA HP & TANGAN 3D MENGAMBANG HALUS
                // =========================================================
                Positioned(
                  top: 237,
                  left: 0,
                  width: 380.87,
                  height: 424.63,
                  child: XemaEntrance(
                    delay: const Duration(milliseconds: 140),
                    duration: const Duration(milliseconds: 560),
                    offsetY: 20,
                    child: XemaAmbientFloat(
                      verticalAmplitude: 12.0,
                      rotationAmplitude: 0.026,
                      period: const Duration(milliseconds: 2800),
                      child: Image.asset(
                        'assets/images/group_277.png',
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return Image.asset(
                            'assets/images/onboarding_hands.png',
                            fit: BoxFit.contain,
                          );
                        },
                      ),
                    ),
                  ),
                ),

                // =========================================================
                // 3. TEKS LOGO "xema" (Masuk Bertahap)
                // =========================================================
                Positioned(
                  top: 616,
                  left: 0,
                  right: 0,
                  child: XemaEntrance(
                    delay: const Duration(milliseconds: 240),
                    offsetY: 18,
                    child: Center(
                      child: Text(
                        'xema',
                        style: GoogleFonts.poppins(
                          fontSize: 40,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFFEAE6E6),
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),
                ),

                // =========================================================
                // 4. TEKS INFORMASI DESKRIPSI
                // =========================================================
                Positioned(
                  top: 696,
                  left: 24,
                  right: 24,
                  child: XemaEntrance(
                    delay: const Duration(milliseconds: 340),
                    offsetY: 18,
                    child: Text(
                      'Solusi dompet digital modern untuk mengatur keuangan\ndan transaksi harianmu dengan lebih cepat dan aman',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.adamina(
                        fontSize: 12,
                        color: const Color(0xFFFFFFFF),
                        height: 1.6,
                      ),
                    ),
                  ),
                ),

                // =========================================================
                // 5. TOMBOL "Lanjut" DENGAN HOVER & PRESS BOUNCE
                // =========================================================
                Positioned(
                  top: 777,
                  left: (393 - 72) / 2,
                  width: 72,
                  height: 28,
                  child: XemaEntrance(
                    delay: const Duration(milliseconds: 440),
                    offsetY: 16,
                    child: XemaHoverScale(
                      enableGlow: true,
                      glowBorderRadius: BorderRadius.circular(8),
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const SignUpScreen(),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFCA31FF),
                          foregroundColor: Colors.white,
                          elevation: 4,
                          padding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: Center(
                          child: Text(
                            'Lanjut',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
