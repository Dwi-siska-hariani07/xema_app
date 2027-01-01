import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'pin_screen.dart';
import 'core/firebase_service.dart';
import 'core/wallet_service.dart';
import 'forget_password_screen.dart';
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  final String? initialEmail;
  final String? initialNotice;

  const LoginScreen({
    super.key,
    this.initialEmail,
    this.initialNotice,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Controller input Email & Password Firebase Auth
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  // Toggle visibilitas sandi & loading state
  bool isPasswordHidden = true;
  bool rememberMe = false;
  bool _isLoading = false;

  // Kode Warna Presisi Figma Xema
  final Color inputBgColor = const Color(0xFFEFE8F8); // Fill kotak #F3D8FF
  final Color strokeColor = const Color(0xFF9867C5); // Border kotak #CA31FF
  final Color textPurple = const Color(0xFF7E51B3); // Judul Login #772096
  final Color hintPurple = const Color(0xFF9867C5); // Teks placeholder #CA31FF
  final Color darkText = const Color(0xFF6B3FA0); // Remember Me & teks utama #570374

  @override
  void initState() {
    super.initState();
    final presetEmail = widget.initialEmail?.trim();
    if (presetEmail != null && presetEmail.isNotEmpty) {
      _emailController.text = presetEmail;
    }
    final notice = widget.initialNotice?.trim();
    if (notice != null && notice.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, color: Colors.white),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      notice,
                      style: GoogleFonts.poppins(fontSize: 12.5),
                    ),
                  ),
                ],
              ),
              backgroundColor: const Color(0xFFC62828),
              duration: const Duration(seconds: 5),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
      });
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.poppins(fontSize: 13)),
        backgroundColor: const Color(0xFFC62828),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _onEmailLogin() async {
    if (_isLoading) return;
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      _showError('Harap isi email dan kata sandi terlebih dahulu.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final credential = await FirebaseService.signInWithEmail(
        email: email,
        password: password,
      );
      if (!mounted || credential.user == null) return;
      WalletService.unblockPin();
      await openFirebasePinFlow(context, 'email');
    } catch (e) {
      if (!mounted) return;
      _showError(e is StateError ? e.message.toString() : FirebaseService.mapAuthError(e));
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _onGoogleLogin() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      final credential = await FirebaseService.signInWithGoogle();
      if (credential == null || !mounted) return;
      if (!mounted || credential.user == null) return;
      WalletService.unblockPin();
      await openFirebasePinFlow(context, 'google');
    } catch (e) {
      if (!mounted) return;
      _showError(e is StateError ? e.message.toString() : FirebaseService.mapAuthError(e));
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: false,
      body: SizedBox(
        width: size.width,
        height: size.height,
        child: FittedBox(
          fit: BoxFit.fill,
          alignment: Alignment.center,
          child: SizedBox(
            // Mengunci kanvas presisi 100% Figma node #30:18 (393 x 852)
            width: 393,
            height: 852,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // =============================================================
                // 1. ELEMEN FIGMA: KUBAH ATAS (Logo & Xema)
                // =============================================================
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 210,
                  child: Image.asset(
                    'assets/images/figma_login_top_dome.png',
                    fit: BoxFit.fill,
                  ),
                ),

                // =============================================================
                // 1B. ELEMEN FIGMA: LENGKUNGAN UNGU BAWAH (Kiri Bawah)
                // Diekstrak persis dari Figma
                // =============================================================
                Positioned(
                  bottom: 0,
                  left: 0,
                  width: 230,
                  height: 130,
                  child: Image.asset(
                    'assets/images/figma_login_bottom_curve.png',
                    fit: BoxFit.fill,
                  ),
                ),

                // =============================================================
                // 2. JUDUL: "Login" (Figma node #30:30)
                // Posisi presisi Figma: top: 275, left: 48
                // Font: Pochaevsk 32, Warna: #772096
                // =============================================================
                Positioned(
                  top: 275,
                  left: 48,
                  child: Text(
                    'Login',
                    style: GoogleFonts.pochaevsk(
                      fontSize: 32,
                      fontWeight: FontWeight.normal,
                      color: textPurple,
                    ),
                  ),
                ),

                // =============================================================
                // 3. KOTAK 1: Email address (Figma Rectangle 20, node #30:31)
                // =============================================================
                Positioned(
                  top: 332,
                  left: (393 - 326) / 2,
                  child: _buildInputField(
                    icon: Icons.email_outlined,
                    hint: 'Email address',
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                  ),
                ),

                // =============================================================
                // 4. KOTAK 2: Password (Figma Rectangle 21, node #30:33)
                // =============================================================
                Positioned(
                  top: 418,
                  left: (393 - 326) / 2,
                  child: _buildInputField(
                    icon: Icons.lock_outline,
                    hint: 'Password',
                    controller: _passwordController,
                    isPassword: true,
                    isObscured: isPasswordHidden,
                    onToggleObscure: () {
                      setState(() {
                        isPasswordHidden = !isPasswordHidden;
                      });
                    },
                  ),
                ),

                // =============================================================
                // 5. ROW: Remember Me & Forgot Password? (Figma nodes #30:35..38)
                // =============================================================
                Positioned(
                  top: 496,
                  left: (393 - 326) / 2 + 5,
                  right: (393 - 326) / 2 + 5,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Remember Me
                      Flexible(
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              rememberMe = !rememberMe;
                            });
                          },
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFD8C7EB),
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(
                                    color: const Color(0xFF7E51B3),
                                    width: 1.2,
                                  ),
                                ),
                                child: rememberMe
                                    ? const Icon(
                                        Icons.check,
                                        size: 18,
                                        color: Color(0xFF6B3FA0),
                                      )
                                    : null,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  'Remember Me',
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.rasa(
                                    fontSize: 18,
                                    color: darkText,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Forgot Password?
                      Flexible(
                        child: GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const ForgetPasswordScreen(),
                              ),
                            );
                          },
                          child: Text(
                            'Forgot Password?',
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.rasa(
                              fontSize: 18,
                              color: hintPurple,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // =============================================================
                // 6. TOMBOL: Log In (Figma Rectangle 23 + Text, node #30:43)
                // =============================================================
                Positioned(
                  top: 554,
                  left: (393 - 326) / 2,
                  child: GestureDetector(
                    onTap: _onEmailLogin,
                    child: Container(
                      width: 326,
                      height: 55,
                      decoration: BoxDecoration(
                        color: inputBgColor,
                        borderRadius: BorderRadius.circular(25),
                        border: Border.all(
                          color: strokeColor,
                          width: 1.0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF7E51B3).withValues(alpha: 0.35),
                            blurRadius: 8,
                            spreadRadius: 1,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Center(
                        child: _isLoading
                            ? SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: darkText,
                                ),
                              )
                            : Text(
                                'Log In',
                                style: GoogleFonts.poppins(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: darkText,
                                ),
                              ),
                      ),
                    ),
                  ),
                ),

                // =============================================================
                // 6B. TOMBOL: Masuk dengan Google (Firebase OAuth)
                // =============================================================
                Positioned(
                  top: 622,
                  left: (393 - 326) / 2,
                  child: GestureDetector(
                    onTap: _onGoogleLogin,
                    child: Container(
                      width: 326,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: strokeColor,
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF7E51B3).withValues(alpha: 0.15),
                            blurRadius: 6,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Image.asset(
                            'assets/icons/google_g.png',
                            width: 18,
                            height: 18,
                            excludeFromSemantics: true,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Masuk dengan Google',
                            style: GoogleFonts.poppins(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: darkText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // =============================================================
                // 7. FOOTER: "Don’t have an account? Sign up" (Figma nodes #30:53, #40:112)
                // =============================================================
                Positioned(
                  top: 688,
                  left: 16,
                  right: 16,
                  child: Center(
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Don’t have an account? ',
                          style: GoogleFonts.pochaevsk(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: darkText,
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const SignUpScreen(),
                              ),
                            );
                          },
                          child: Text(
                            'Sign up',
                            style: GoogleFonts.pochaevsk(
                              fontSize: 16,
                              color: hintPurple,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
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

  // ============================================================================
  // WIDGET KOTAK INPUT (Figma EL-326ed6de: Fill #F3D8FF, Stroke #CA31FF, Radius 25)
  // Glow Shadow Ungu Asli Figma: rgba(119, 32, 150, 0.35)
  // ============================================================================
  Widget _buildInputField({
    required IconData icon,
    required String hint,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
    bool isPassword = false,
    bool isObscured = true,
    VoidCallback? onToggleObscure,
  }) {
    return Container(
      width: 326,
      height: 55,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: inputBgColor,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(
          color: strokeColor,
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7E51B3).withValues(alpha: 0.35),
            blurRadius: 8,
            spreadRadius: 1,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 22,
            color: const Color(0xFF1E1E1E),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: keyboardType,
              keyboardAppearance: Brightness.light,
              obscureText: isPassword && isObscured,
              style: GoogleFonts.rasa(
                fontSize: 21,
                color: darkText,
                fontWeight: FontWeight.normal,
              ),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: GoogleFonts.rasa(
                  fontSize: 21,
                  color: hintPurple,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (isPassword && onToggleObscure != null)
            GestureDetector(
              onTap: onToggleObscure,
              child: Padding(
                padding: const EdgeInsets.only(left: 8.0),
                child: SizedBox(
                  width: 24,
                  height: 14,
                  child: isObscured
                      ? CustomPaint(painter: _ClosedEyePainter())
                      : const Icon(
                          Icons.visibility_outlined,
                          size: 20,
                          color: Color(0xFF1E1E1E),
                        ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ============================================================================
// CUSTOM PAINTER: Ikon Mata Tertutup Tidur (Vector Asli Figma #302:135)
// ============================================================================
class _ClosedEyePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF1E1E1E)
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final path = Path();
    path.moveTo(0, size.height * 0.35);
    path.quadraticBezierTo(
      size.width / 2,
      size.height * 0.85,
      size.width,
      size.height * 0.35,
    );
    canvas.drawPath(path, paint);

    // 3 Bulu mata bawah
    canvas.drawLine(
      Offset(size.width * 0.25, size.height * 0.65),
      Offset(size.width * 0.15, size.height * 1.05),
      paint,
    );
    canvas.drawLine(
      Offset(size.width * 0.50, size.height * 0.80),
      Offset(size.width * 0.50, size.height * 1.25),
      paint,
    );
    canvas.drawLine(
      Offset(size.width * 0.75, size.height * 0.65),
      Offset(size.width * 0.85, size.height * 1.05),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
