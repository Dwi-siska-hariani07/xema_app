import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'core/api_service.dart';
import 'login_screen.dart';

class ResetPasswordScreen extends StatefulWidget {
  final String? email;
  final String? otp;

  const ResetPasswordScreen({super.key, this.email, this.otp});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _rePasswordController = TextEditingController();

  bool _isNewPasswordObscured = true;
  bool _isRePasswordObscured = true;

  // Status popup modal dialog "Reset Success"
  bool _showSuccessPopup = false;

  // Warna Presisi Sesuai Figma
  final Color primaryPurple = const Color(0xFFB952DD); // #B952DD Tombol Reset
  final Color textDarkPurple = const Color(0xFF1E1E1E); // Warna icon back arrow hitam presisi Figma
  final Color inputBorderColor = const Color(0xFFD9D9D9); // #D9D9D9 Border input

  @override
  void dispose() {
    _newPasswordController.dispose();
    _rePasswordController.dispose();
    super.dispose();
  }

  Future<void> _onResetPressed() async {
    final newPass = _newPasswordController.text;
    final rePass = _rePasswordController.text;
    if (newPass.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password baru minimal 6 karakter.'),
          backgroundColor: Color(0xFFC62828),
        ),
      );
      return;
    }
    if (newPass != rePass) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Konfirmasi password tidak cocok.'),
          backgroundColor: Color(0xFFC62828),
        ),
      );
      return;
    }
    if (widget.email != null && widget.otp != null) {
      final res = await ApiService.resetPasswordWithOtp(
        email: widget.email!,
        otp: widget.otp!,
        password: newPass,
      );
      if (!mounted) return;
      if (!res.ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(res.message),
            backgroundColor: const Color(0xFFC62828),
          ),
        );
        return;
      }
    }
    setState(() {
      _showSuccessPopup = true;
    });
  }

  void _onClosePopup() {
    setState(() {
      _showSuccessPopup = false;
    });
    // Setelah sukses, arahkan kembali ke LoginScreen
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (route) => false,
    );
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
            // Kanvas presisi 1:1 Figma (393 x 852)
            width: 393,
            height: 852,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // =============================================================
                // 1. ELEMEN FIGMA ASLI: LENGKUNGAN UNGU KANAN ATAS (PERSIS 1:1 DARI FIGMA)
                // Diekstrak langsung dari artboard Figma tanpa blur tiruan
                // =============================================================
                Positioned(
                  top: 0,
                  right: 0,
                  width: 221,
                  height: 158,
                  child: Image.asset(
                    'assets/images/figma_reset_top_right_exact.png',
                    fit: BoxFit.fill,
                    errorBuilder: (_, __, ___) => const SizedBox(),
                  ),
                ),

                // =============================================================
                // 2. ELEMEN FIGMA ASLI: LENGKUNGAN UNGU KIRI BAWAH (PERSIS 1:1 DARI FIGMA)
                // Diekstrak langsung dari artboard Figma tanpa blur tiruan
                // =============================================================
                Positioned(
                  bottom: 0,
                  left: 0,
                  width: 265,
                  height: 136,
                  child: Image.asset(
                    'assets/images/figma_reset_bot_left_exact.png',
                    fit: BoxFit.fill,
                    errorBuilder: (_, __, ___) => const SizedBox(),
                  ),
                ),

                // =============================================================
                // 3. HEADER: TOMBOL KEMBALI (<)
                // Posisi persis Figma referensi: top=63, left=18
                // =============================================================
                Positioned(
                  top: 63,
                  left: 18,
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 36,
                      height: 36,
                      color: Colors.transparent,
                      alignment: Alignment.centerLeft,
                      child: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 22,
                        color: Colors.black,
                      ),
                    ),
                  ),
                ),

                // =============================================================
                // 4. ILUSTRASI KOMPUTER FIGMA (Monitor lavender + bezel/kaki ungu + gembok emas terbuka + 4 asterisk)
                // =============================================================
                Positioned(
                  top: 158,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: SizedBox(
                      width: 214,
                      height: 172,
                      child: CustomPaint(
                        painter: _FigmaResetMonitorPainter(),
                      ),
                    ),
                  ),
                ),

                // =============================================================
                // 5. TEKS PETUNJUK: "Use at least 6 characters strong password"
                // =============================================================
                Positioned(
                  top: 374,
                  left: 20,
                  right: 20,
                  child: Text(
                    'Use at least 6 characters strong password',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.rasa(
                      fontSize: 18,
                      height: 1.25,
                      fontWeight: FontWeight.normal,
                      color: const Color(0xFF222222),
                    ),
                  ),
                ),

                // =============================================================
                // 6. INPUT 1: "Enter new password"
                // =============================================================
                Positioned(
                  top: 432,
                  left: 22,
                  width: 349,
                  height: 54,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFFE0E0E0),
                        width: 1.0,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.lock_outline_rounded,
                          size: 21,
                          color: Color(0xFF444444),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: TextField(
                            controller: _newPasswordController,
                            obscureText: _isNewPasswordObscured,
                            style: GoogleFonts.rasa(
                              fontSize: 18,
                              color: const Color(0xFF1E1E1E),
                            ),
                            decoration: InputDecoration(
                              hintText: 'Enter new password',
                              hintStyle: GoogleFonts.rasa(
                                fontSize: 18,
                                color: const Color(0xFF757575),
                              ),
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              _isNewPasswordObscured = !_isNewPasswordObscured;
                            });
                          },
                          child: Icon(
                            _isNewPasswordObscured
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            size: 21,
                            color: const Color(0xFF555555),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // =============================================================
                // 7. INPUT 2: "Re enter password"
                // =============================================================
                Positioned(
                  top: 506,
                  left: 22,
                  width: 349,
                  height: 54,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFFE0E0E0),
                        width: 1.0,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.lock_outline_rounded,
                          size: 21,
                          color: Color(0xFF444444),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: TextField(
                            controller: _rePasswordController,
                            obscureText: _isRePasswordObscured,
                            style: GoogleFonts.rasa(
                              fontSize: 18,
                              color: const Color(0xFF1E1E1E),
                            ),
                            decoration: InputDecoration(
                              hintText: 'Re enter password',
                              hintStyle: GoogleFonts.rasa(
                                fontSize: 18,
                                color: const Color(0xFF757575),
                              ),
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              _isRePasswordObscured = !_isRePasswordObscured;
                            });
                          },
                          child: Icon(
                            _isRePasswordObscured
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            size: 21,
                            color: const Color(0xFF555555),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // =============================================================
                // 8. TOMBOL "Reset" (Figma Solid Purple #B952DD)
                // =============================================================
                Positioned(
                  top: 590,
                  left: 44,
                  width: 305,
                  height: 48,
                  child: GestureDetector(
                    onTap: _onResetPressed,
                    child: Container(
                      decoration: BoxDecoration(
                        color: primaryPurple,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: const Color(0xFF1C0823),
                          width: 0.8,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: primaryPurple.withValues(alpha: 0.35),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'Reset',
                        style: GoogleFonts.poppins(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),

                // =============================================================
                // 9. ELEMEN MODAL POPUP: "Reset Successfull"
                // =============================================================
                if (_showSuccessPopup) ...[
                  // Dimmed overlay backdrop
                  Positioned.fill(
                    child: GestureDetector(
                      onTap: _onClosePopup,
                      child: Container(
                        color: Colors.black.withValues(alpha: 0.35),
                      ),
                    ),
                  ),

                  // Popup Dialog Card
                  Positioned(
                    top: 290,
                    left: (393 - 265) / 2,
                    width: 265,
                    height: 250,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.18),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Stack(
                        children: [
                          // Tombol Close (x) kecil di sudut kanan atas
                          Positioned(
                            top: 12,
                            right: 14,
                            child: GestureDetector(
                              onTap: _onClosePopup,
                              child: const Icon(
                                Icons.close_rounded,
                                size: 20,
                                color: Color(0xFF555555),
                              ),
                            ),
                          ),

                          // Konten Modal: Lingkaran Centang Ungu + Teks "Reset Successfull"
                          Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                GestureDetector(
                                  onTap: _onClosePopup,
                                  child: Container(
                                    width: 76,
                                    height: 76,
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Color(0xFFB952DD),
                                    ),
                                    child: const Icon(
                                      Icons.check_rounded,
                                      size: 48,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 24),
                                Text(
                                  'Reset Successfull',
                                  style: GoogleFonts.poppins(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FigmaResetMonitorPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final monitorRect = Rect.fromLTWH(0, 0, w, h * 0.78);
    final screenPaint = Paint()..color = const Color(0xFFF1D4FC);
    final purplePaint = Paint()..color = const Color(0xFFCF42F8);

    // 1. Layar monitor pastel lavender
    canvas.drawRRect(
      RRect.fromRectAndRadius(monitorRect, const Radius.circular(14)),
      screenPaint,
    );

    // 2. Bezel bawah monitor ungu cerah
    canvas.save();
    canvas.clipRRect(
      RRect.fromRectAndRadius(monitorRect, const Radius.circular(14)),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.60, w, h * 0.20),
      purplePaint,
    );
    canvas.restore();

    // 3. Leher dudukan monitor
    final neckPath = Path()
      ..moveTo(w * 0.42, h * 0.78)
      ..lineTo(w * 0.58, h * 0.78)
      ..lineTo(w * 0.63, h * 0.92)
      ..lineTo(w * 0.37, h * 0.92)
      ..close();
    canvas.drawPath(neckPath, purplePaint);

    // 4. Alas dudukan horizontal
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.28, h * 0.90, w * 0.44, h * 0.085),
        const Radius.circular(8),
      ),
      purplePaint,
    );

    // 5. Gembok emas terbuka di tengah layar
    final cx = w * 0.50;
    final shacklePaint = Paint()
      ..color = const Color(0xFF9A9185)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.5
      ..strokeCap = StrokeCap.round;

    final shackleRect = Rect.fromCenter(
      center: Offset(cx, h * 0.19),
      width: 24,
      height: 26,
    );
    canvas.drawArc(shackleRect, 3.35, 3.05, false, shacklePaint);

    final lockBody = Rect.fromCenter(
      center: Offset(cx, h * 0.28),
      width: 34,
      height: 28,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(lockBody, const Radius.circular(5)),
      Paint()..color = const Color(0xFFE7B82C),
    );

    final keyholePaint = Paint()..color = const Color(0xFF5A4512);
    canvas.drawCircle(Offset(cx, h * 0.265), 2.8, keyholePaint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, h * 0.295), width: 2.6, height: 6.5),
        const Radius.circular(1.3),
      ),
      keyholePaint,
    );

    // 6. Empat simbol '*' tebal warna abu gelap di bawah gembok
    final starPaint = Paint()
      ..color = const Color(0xFF5C555F)
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    const offsets = [-39.0, -13.0, 13.0, 39.0];
    final yStar = h * 0.48;
    const r = 6.2;
    for (final dx in offsets) {
      final sx = cx + dx;
      canvas.drawLine(Offset(sx, yStar - r), Offset(sx, yStar + r), starPaint);
      canvas.drawLine(
        Offset(sx - r * 0.86, yStar - r * 0.5),
        Offset(sx + r * 0.86, yStar + r * 0.5),
        starPaint,
      );
      canvas.drawLine(
        Offset(sx - r * 0.86, yStar + r * 0.5),
        Offset(sx + r * 0.86, yStar - r * 0.5),
        starPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
