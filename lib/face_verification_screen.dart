import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'beranda_screen.dart';

class FaceVerificationScreen extends StatefulWidget {
  final VoidCallback? onSuccess;
  final bool isFromResetPassword;

  const FaceVerificationScreen({
    super.key,
    this.onSuccess,
    this.isFromResetPassword = false,
  });

  @override
  State<FaceVerificationScreen> createState() => _FaceVerificationScreenState();
}

enum FaceVerifyStep {
  guideline, // Tampilan 1: Panduan verifikasi wajah & tombol Scan Face
  blinking,  // Tampilan 2: "Kedipkan Mata" + lingkaran wajah
  scanning,  // Tampilan 3: Animasi radar scanning lingkaran ungu
  successDialog, // Tampilan 4: Reset Success / Login Verified popup
}

class _FaceVerificationScreenState extends State<FaceVerificationScreen> {
  FaceVerifyStep _currentStep = FaceVerifyStep.guideline;

  // Warna presisi sesuai desain Figma
  final Color primaryPurple = const Color(0xFFC75FEB); // Ungu tombol & aksen
  final Color lightPurpleDome = const Color(0xFFE497FF); // Kubah lengkung kanan atas
  final Color bannerPurple = const Color(0xFFC75FEB); // Strip ungu Melakukan Verifikasi Wajah
  final Color textDark = const Color(0xFF1E1E1E);

  void _startFaceVerification() {
    setState(() {
      _currentStep = FaceVerifyStep.blinking;
    });

    // Simulasi deteksi kedipan mata setelah 2.5 detik
    Timer(const Duration(milliseconds: 2500), () {
      if (!mounted) return;
      setState(() {
        _currentStep = FaceVerifyStep.scanning;
      });

      // Proses scanning wajah selama 2 detik
      Timer(const Duration(milliseconds: 2200), () {
        if (!mounted) return;
        setState(() {
          _currentStep = FaceVerifyStep.successDialog;
        });
      });
    });
  }

  void _finishVerification() {
    if (widget.onSuccess != null) {
      widget.onSuccess!();
    } else {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const BerandaScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SizedBox(
        width: size.width,
        height: size.height,
        child: FittedBox(
          fit: BoxFit.fill,
          alignment: Alignment.center,
          child: SizedBox(
            width: 393,
            height: 852,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // =============================================================
                // 1. LATAR BELAKANG & DEKORASI KUBAH FIGMA
                // =============================================================
                // Elips terpotong ungu muda di tepi kanan atas (di atas banner)
                Positioned(
                  top: -65,
                  right: -45,
                  width: 200,
                  height: 155,
                  child: Container(
                    decoration: BoxDecoration(
                      color: lightPurpleDome.withValues(alpha: 0.65),
                      borderRadius: const BorderRadius.all(
                        Radius.elliptical(200, 155),
                      ),
                    ),
                  ),
                ),

                // Lengkungan ungu kecil di kiri bawah (untuk screen success)
                if (_currentStep == FaceVerifyStep.successDialog)
                  Positioned(
                    bottom: -30,
                    left: -30,
                    width: 170,
                    height: 170,
                    child: Container(
                      decoration: BoxDecoration(
                        color: lightPurpleDome.withValues(alpha: 0.5),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),

                // =============================================================
                // 2. HEADER TOP BAR (Back Arrow + "Verify it's you")
                // =============================================================
                Positioned(
                  top: 55,
                  left: 20,
                  right: 20,
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () {
                          if (Navigator.canPop(context)) {
                            Navigator.pop(context);
                          }
                        },
                        behavior: HitTestBehavior.opaque,
                        child: const Padding(
                          padding: EdgeInsets.all(8.0),
                          child: Icon(
                            Icons.arrow_back_ios_new,
                            size: 20,
                            color: Colors.black,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        "Verify it's you",
                        style: GoogleFonts.robotoSlab(
                          fontSize: 21,
                          fontWeight: FontWeight.w600,
                          color: Colors.black,
                        ),
                      ),
                    ],
                  ),
                ),

                // =============================================================
                // 3. KONTEN MASING-MASING LANGKAH (STEP)
                // =============================================================
                if (_currentStep == FaceVerifyStep.guideline)
                  _buildGuidelineStep()
                else if (_currentStep == FaceVerifyStep.blinking ||
                    _currentStep == FaceVerifyStep.scanning)
                  _buildScanningStep()
                else if (_currentStep == FaceVerifyStep.successDialog)
                  _buildSuccessStep(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // TAMPILAN 1: PANDUAN VERIFIKASI WAJAH
  // ===========================================================================
  Widget _buildGuidelineStep() {
    return Positioned.fill(
      top: 112,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          children: [
            // Contoh Foto: Benar vs Salah (Oval vertikal 115x155 tanpa border)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Foto Benar
                Column(
                  children: [
                    SizedBox(
                      width: 115,
                      height: 155,
                      child: ClipOval(
                        child: Image.asset(
                          'assets/images/face_photo_correct.png',
                          fit: BoxFit.cover,
                          filterQuality: FilterQuality.high,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.person,
                            size: 70,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.check, size: 16, color: Colors.black),
                        const SizedBox(width: 4),
                        Text(
                          'Benar',
                          style: GoogleFonts.robotoSlab(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.black,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(width: 36),
                // Foto Salah
                Column(
                  children: [
                    SizedBox(
                      width: 115,
                      height: 155,
                      child: ClipOval(
                        child: Image.asset(
                          'assets/images/face_photo_wrong.png',
                          fit: BoxFit.cover,
                          filterQuality: FilterQuality.high,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.person_off,
                            size: 70,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.close, size: 16, color: Colors.black),
                        const SizedBox(width: 4),
                        Text(
                          'Salah',
                          style: GoogleFonts.robotoSlab(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.black,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 22),

            // Kartu Panduan Verifikasi Wajah (Bersudut tajam/kotak)
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.zero,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Banner Header Ungu Solid
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 14,
                    ),
                    decoration: BoxDecoration(
                      color: primaryPurple,
                      borderRadius: BorderRadius.zero,
                    ),
                    child: Text(
                      'Panduan verifikasi wajah',
                      style: GoogleFonts.robotoSlab(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  // Poin-poin Instruksi (Font Serif hitam, spasi rapat)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildGuidelinePoint(
                          'Pastikan wajah kamu terlihat dengan pencahayaan yang cukup, tidak buram dan tidak gelap.',
                        ),
                        const SizedBox(height: 7),
                        _buildGuidelinePoint(
                          'Kedipkan mata untuk verifikasi wajah.',
                        ),
                        const SizedBox(height: 7),
                        _buildGuidelinePoint(
                          'Foto yang diambil tidak perlu disertai foto KTP.',
                        ),
                        const SizedBox(height: 7),
                        _buildGuidelinePoint(
                          'Pastikan scan wajah dengan posisi lurus.',
                        ),
                        const SizedBox(height: 7),
                        _buildGuidelinePoint(
                          'Pengambilan gambar hanya dapat dilakukan maksimal 3 kali.',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),

            // Tombol "Scan Face" (width: 220, height: 44, radius: 14, border hitam tipis)
            GestureDetector(
              onTap: _startFaceVerification,
              child: Container(
                width: 220,
                height: 44,
                margin: const EdgeInsets.only(bottom: 42),
                decoration: BoxDecoration(
                  color: primaryPurple,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.black,
                    width: 1.0,
                  ),
                ),
                child: Center(
                  child: Text(
                    'Scan Face',
                    style: GoogleFonts.robotoSlab(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGuidelinePoint(String text) {
    return Text(
      text,
      style: GoogleFonts.robotoSlab(
        fontSize: 11.5,
        color: Colors.black,
        height: 1.35,
      ),
    );
  }

  // ===========================================================================
  // TAMPILAN 2 & 3: SCANNING WAJAH (Kedipkan Mata & Animasi Radar)
  // ===========================================================================
  Widget _buildScanningStep() {
    final isScanning = _currentStep == FaceVerifyStep.scanning;

    return Positioned.fill(
      top: 110,
      child: Column(
        children: [
          // Banner Strip Ungu Full-Width: Melakukan Verifikasi Wajah
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 8),
            color: bannerPurple,
            alignment: Alignment.center,
            child: Text(
              'Melakukan Verifikasi Wajah',
              style: GoogleFonts.robotoSlab(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 36),

          // Teks Instruksi: "Kedipkan Mata" ungu di tengah
          Text(
            'Kedipkan Mata',
            style: GoogleFonts.robotoSlab(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: primaryPurple,
            ),
          ),
          const SizedBox(height: 44),

          // Lingkaran Preview Wajah (210x210):
          // Screen 2 polos tanpa border/glow, Screen 3 border ungu solid tipis tanpa glow buram
          Center(
            child: Container(
              width: 210,
              height: 210,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: isScanning
                    ? Border.all(
                        color: primaryPurple,
                        width: 2.5,
                      )
                    : null,
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/images/face_avatar_v.png',
                  fit: BoxFit.cover,
                  filterQuality: FilterQuality.high,
                  errorBuilder: (_, __, ___) => Image.asset(
                    'assets/images/face_photo_correct.png',
                    fit: BoxFit.cover,
                    filterQuality: FilterQuality.high,
                    errorBuilder: (_, __, ___) => Container(
                      color: const Color(0xFFF3D8FF),
                      child: const Icon(
                        Icons.face,
                        size: 100,
                        color: Color(0xFF772096),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 35),

          // Indikator Loading saat Scanning (Screen 3)
          if (isScanning)
            Column(
              children: [
                SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    valueColor: AlwaysStoppedAnimation<Color>(primaryPurple),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Sedang memverifikasi...',
                  style: GoogleFonts.robotoSlab(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  // ===========================================================================
  // TAMPILAN 4: POPUP SUKSES FIGMA (Reset Success / Verification Success)
  // ===========================================================================
  Widget _buildSuccessStep() {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.35),
        child: Center(
          child: Container(
            width: 290,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 25,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Tombol Close 'X' di pojok kanan atas dialog
                Align(
                  alignment: Alignment.topRight,
                  child: GestureDetector(
                    onTap: _finishVerification,
                    child: const Icon(
                      Icons.close,
                      size: 20,
                      color: Colors.grey,
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Icon Centang Ungu Bulat
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCA31FF),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFCA31FF).withValues(alpha: 0.35),
                        blurRadius: 15,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.check_rounded,
                      size: 42,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Teks "Reset Successfull" / "Verification Success"
                Text(
                  widget.isFromResetPassword
                      ? 'Reset Successfull'
                      : 'Verification Successfull',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: textDark,
                  ),
                ),
                const SizedBox(height: 24),

                // Tombol Lanjut / Selesai
                GestureDetector(
                  onTap: _finishVerification,
                  child: Container(
                    width: double.infinity,
                    height: 42,
                    decoration: BoxDecoration(
                      color: primaryPurple,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: Text(
                        widget.isFromResetPassword ? 'Lanjut' : 'Lanjut ke Beranda',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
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
