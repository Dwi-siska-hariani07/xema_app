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
  final FocusNode _newPasswordFocus = FocusNode();
  final FocusNode _rePasswordFocus = FocusNode();
  final ScrollController _scrollController = ScrollController();

  bool _isNewPasswordObscured = true;
  bool _isRePasswordObscured = true;

  // Status popup modal dialog "Reset Success" & proses submit
  bool _showSuccessPopup = false;
  bool _isSubmitting = false;

  // Warna Presisi Sesuai Figma
  final Color primaryPurple = const Color(0xFFA655D9); // #B952DD Tombol Reset
  final Color textDarkPurple = const Color(0xFF1E1E1E); // Warna icon back arrow hitam presisi Figma
  final Color inputBorderColor = const Color(0xFFD9D9D9); // #D9D9D9 Border input

  @override
  void initState() {
    super.initState();
    _newPasswordFocus.addListener(_scrollToInputsOnFocus);
    _rePasswordFocus.addListener(_scrollToInputsOnFocus);
  }

  void _scrollToInputsOnFocus() {
    if (!(_newPasswordFocus.hasFocus || _rePasswordFocus.hasFocus)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose() {
    _newPasswordFocus.removeListener(_scrollToInputsOnFocus);
    _rePasswordFocus.removeListener(_scrollToInputsOnFocus);
    _newPasswordFocus.dispose();
    _rePasswordFocus.dispose();
    _scrollController.dispose();
    _newPasswordController.dispose();
    _rePasswordController.dispose();
    super.dispose();
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required FocusNode focusNode,
    required String hintText,
    required bool obscured,
    required VoidCallback onToggleObscured,
    required TextInputAction textInputAction,
    ValueChanged<String>? onSubmitted,
  }) {
    return Container(
      height: 54,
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
              controller: controller,
              focusNode: focusNode,
              textInputAction: textInputAction,
              onSubmitted: onSubmitted,
              obscureText: obscured,
              style: GoogleFonts.rasa(
                fontSize: 18,
                color: const Color(0xFF1E1E1E),
              ),
              decoration: InputDecoration(
                hintText: hintText,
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
            onTap: onToggleObscured,
            child: Icon(
              obscured
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              size: 21,
              color: const Color(0xFF555555),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _onResetPressed() async {
    if (_isSubmitting || _showSuccessPopup) return;

    final newPass = _newPasswordController.text;
    final rePass = _rePasswordController.text;
    if (newPass.length < 6) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Password baru minimal 6 karakter.'),
            backgroundColor: Color(0xFFC62828),
          ),
        );
      return;
    }
    if (newPass != rePass) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Konfirmasi password tidak cocok.'),
            backgroundColor: Color(0xFFC62828),
          ),
        );
      return;
    }

    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() => _isSubmitting = true);

    try {
      if (widget.email != null && widget.otp != null) {
        final res = await ApiService.resetPasswordWithOtp(
          email: widget.email!,
          otp: widget.otp!,
          password: newPass,
        );
        if (!mounted) return;
        if (!res.ok) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(res.message),
                backgroundColor: const Color(0xFFC62828),
              ),
            );
          return;
        }
      }
      if (!mounted) return;
      setState(() {
        _showSuccessPopup = true;
      });
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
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
    final mq = MediaQuery.of(context);
    final size = mq.size;
    final bottomInset = mq.viewInsets.bottom;
    final hScale = (size.width / 393).clamp(0.85, 1.2);
    final vScale = (size.height / 852).clamp(0.60, 1.15);
    final artScale = hScale < vScale ? hScale : vScale;

    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: false,
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: Stack(
          children: [
            // 1. LENGKUNGAN UNGU KANAN ATAS (fixed agar tidak gepeng saat keyboard muncul)
            Positioned(
              top: 0,
              right: 0,
              width: 221 * artScale,
              height: 158 * artScale,
              child: IgnorePointer(
                child: Image.asset(
                  'assets/images/figma_reset_top_right_exact.png',
                  fit: BoxFit.fill,
                  errorBuilder: (_, __, ___) => const SizedBox(),
                ),
              ),
            ),

            // 2. LENGKUNGAN UNGU KIRI BAWAH (fixed di dasar layar)
            Positioned(
              bottom: 0,
              left: 0,
              width: 265 * artScale,
              height: 136 * artScale,
              child: IgnorePointer(
                child: Image.asset(
                  'assets/images/figma_reset_bot_left_exact.png',
                  fit: BoxFit.fill,
                  errorBuilder: (_, __, ___) => const SizedBox(),
                ),
              ),
            ),

            // 3. KONTEN UTAMA SCROLLABLE SAAT KEYBOARD TERBUKA
            Positioned.fill(
              child: Padding(
                padding: EdgeInsets.only(bottom: bottomInset),
                child: SingleChildScrollView(
                  controller: _scrollController,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(
                    22,
                    58 * vScale,
                    22,
                    24 * vScale,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 349),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // HEADER: TOMBOL KEMBALI (<)
                          Align(
                            alignment: Alignment.centerLeft,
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
                          SizedBox(height: 54 * vScale),

                          // ILUSTRASI KOMPUTER FIGMA
                          Center(
                            child: SizedBox(
                              width: 214 * artScale,
                              height: 172 * artScale,
                              child: CustomPaint(
                                painter: _FigmaResetMonitorPainter(),
                              ),
                            ),
                          ),
                          SizedBox(height: 44 * vScale),

                          // TEKS PETUNJUK
                          Text(
                            'Use at least 6 characters strong password',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.rasa(
                              fontSize: 18,
                              height: 1.25,
                              fontWeight: FontWeight.normal,
                              color: const Color(0xFF222222),
                            ),
                          ),
                          SizedBox(height: 36 * vScale),

                          // INPUT 1: "Enter new password"
                          _buildPasswordField(
                            controller: _newPasswordController,
                            focusNode: _newPasswordFocus,
                            hintText: 'Enter new password',
                            obscured: _isNewPasswordObscured,
                            onToggleObscured: () {
                              setState(() {
                                _isNewPasswordObscured =
                                    !_isNewPasswordObscured;
                              });
                            },
                            textInputAction: TextInputAction.next,
                            onSubmitted: (_) =>
                                _rePasswordFocus.requestFocus(),
                          ),
                          SizedBox(height: 20 * vScale),

                          // INPUT 2: "Re enter password"
                          _buildPasswordField(
                            controller: _rePasswordController,
                            focusNode: _rePasswordFocus,
                            hintText: 'Re enter password',
                            obscured: _isRePasswordObscured,
                            onToggleObscured: () {
                              setState(() {
                                _isRePasswordObscured =
                                    !_isRePasswordObscured;
                              });
                            },
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _onResetPressed(),
                          ),
                          SizedBox(height: 30 * vScale),

                          // TOMBOL "Reset"
                          Center(
                            child: SizedBox(
                              width: 305,
                              height: 48,
                              child: GestureDetector(
                                onTap: _isSubmitting ? null : _onResetPressed,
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
                                        color: primaryPurple.withValues(
                                            alpha: 0.35),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  alignment: Alignment.center,
                                  child: _isSubmitting
                                      ? const SizedBox(
                                          width: 22,
                                          height: 22,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.5,
                                            color: Colors.white,
                                          ),
                                        )
                                      : Text(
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
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // 4. MODAL POPUP: "Reset Successfull"
            if (_showSuccessPopup) ...[
              Positioned.fill(
                child: GestureDetector(
                  onTap: _onClosePopup,
                  child: Container(
                    color: Colors.black.withValues(alpha: 0.35),
                  ),
                ),
              ),
              Center(
                child: Container(
                  width: 265,
                  height: 250,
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
                                  color: Color(0xFFA655D9),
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
    );
  }
}

class _FigmaResetMonitorPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final monitorRect = Rect.fromLTWH(0, 0, w, h * 0.78);
    final screenPaint = Paint()..color = const Color(0xFFD5B3EE);
    final purplePaint = Paint()..color = const Color(0xFF8B29C2);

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
