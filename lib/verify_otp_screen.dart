import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'core/api_service.dart';
import 'reset_password_screen.dart';

class VerifyOtpScreen extends StatefulWidget {
  final String? email;
  final String? maskedEmail;

  const VerifyOtpScreen({super.key, this.email, this.maskedEmail});

  @override
  State<VerifyOtpScreen> createState() => _VerifyOtpScreenState();
}

class _VerifyOtpScreenState extends State<VerifyOtpScreen> {
  // 6 Controller & FocusNode untuk kotak OTP 6 digit
  final List<TextEditingController> _otpControllers =
      List.generate(6, (index) => TextEditingController());
  final List<FocusNode> _otpFocusNodes =
      List.generate(6, (index) => FocusNode());
  int _remainingSeconds = 60;
  Timer? _countdownTimer;
  bool _isKeyboardOpen = false;
  int _activeOtpIndex = 0;

  @override
  void initState() {
    super.initState();
    for (int i = 0; i < _otpFocusNodes.length; i++) {
      _otpFocusNodes[i].addListener(() {
        if (_otpFocusNodes[i].hasFocus && mounted) {
          setState(() {
            _activeOtpIndex = i;
            _isKeyboardOpen = true;
          });
        }
      });
    }
    _startTimer();
  }

  void _onKeyPress(String digit) {
    final idx = _activeOtpIndex.clamp(0, 5);
    setState(() {
      _otpControllers[idx].value = TextEditingValue(
        text: digit,
        selection: const TextSelection.collapsed(offset: 1),
      );
      if (idx < 5) {
        _activeOtpIndex = idx + 1;
        _otpFocusNodes[_activeOtpIndex].requestFocus();
      }
    });
  }

  void _onDelete() {
    final idx = _activeOtpIndex.clamp(0, 5);
    setState(() {
      if (_otpControllers[idx].text.isNotEmpty) {
        _otpControllers[idx].clear();
      } else if (idx > 0) {
        _activeOtpIndex = idx - 1;
        _otpControllers[_activeOtpIndex].clear();
        _otpFocusNodes[_activeOtpIndex].requestFocus();
      }
    });
  }

  void _onCloseKeyboard() {
    FocusScope.of(context).unfocus();
    setState(() => _isKeyboardOpen = false);
  }

  void _startTimer() {
    _countdownTimer?.cancel();
    setState(() => _remainingSeconds = 60);
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds > 0) {
        setState(() => _remainingSeconds--);
      } else {
        timer.cancel();
      }
    });
  }

  // Warna Presisi Sesuai Figma
  final Color primaryPurple = const Color(0xFFA655D9); // Warna solid tombol Verify (#B952DD)
  final Color textDarkPurple = const Color(0xFF52086B); // Warna teks judul & deskripsi
  final Color boxBorderColor = const Color(0xFFD9D9D9); // Warna garis border kotak OTP
  final Color linkPurple = const Color(0xFF8B29C2); // Warna ungu link Resend

  // Style font Pochaevsk resmi dari Google Fonts
  TextStyle pochaevskFont({
    double fontSize = 16,
    FontWeight fontWeight = FontWeight.normal,
    Color? color,
    double? height,
    List<Shadow>? shadows,
  }) {
    return GoogleFonts.pochaevsk(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? textDarkPurple,
      height: height,
      shadows: shadows,
    );
  }

  String _formatMaskedEmail(String email) {
    final trimmed = email.trim();
    final parts = trimmed.split('@');
    if (parts.length != 2) return trimmed;
    final local = parts[0];
    final visible = local.length <= 2 ? local : local.substring(0, 2);
    return '$visible***@${parts[1]}';
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    for (var controller in _otpControllers) {
      controller.dispose();
    }
    for (var node in _otpFocusNodes) {
      node.dispose();
    }
    super.dispose();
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
            // Mengunci kanvas presisi 100% Figma (393 x 852)
            width: 393,
            height: 852,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOut,
                    transform: Matrix4.translationValues(
                      0,
                      _isKeyboardOpen ? -130 : 0,
                      0,
                    ),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        // =========================================================================
                        // 1. HEADER: TOMBOL KEMBALI (<) DAN JUDUL "Verify OTP"
                // Posisi persis disamakan dengan Forget Password: top=57, left=10
                // =========================================================================
                Positioned(
                  top: 57,
                  left: 10,
                  right: 16,
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          width: 40,
                          height: 40,
                          color: Colors.transparent,
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.arrow_back_ios_new_rounded,
                            size: 22,
                            color: textDarkPurple,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Verify OTP',
                            style: pochaevskFont(
                              fontSize: 32,
                              fontWeight: FontWeight.normal,
                              color: textDarkPurple,
                              shadows: const [
                                BoxShadow(
                                  color: Color(0x40000000),
                                  offset: Offset(0, 4),
                                  blurRadius: 4,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // =========================================================================
                // 2. ILUSTRASI LENGKAP PERSIS FIGMA ASLI (Tangan, HP, Balon OTP, Lingkaran Ungu)
                // Gambar diekstrak langsung 100% dari artboard Figma tanpa distorsi
                // =========================================================================
                Positioned(
                  top: 110,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Image.asset(
                      'assets/images/figma_verify_otp_illustration_exact.png',
                      width: 360,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),

                // =========================================================================
                // 3. TEKS DESKRIPSI
                // Informasi pengiriman OTP 6 digit ke email terdaftar
                // =========================================================================
                Positioned(
                  top: 358,
                  left: 24,
                  right: 24,
                  child: Text(
                    widget.email != null && widget.email!.trim().isNotEmpty
                        ? 'Kami telah mengirim kode OTP 6 digit ke email ${widget.maskedEmail ?? _formatMaskedEmail(widget.email!)}. Silakan cek email dan masukkan kodenya di bawah.'
                        : 'We have just sent a 6 digit code to your registered email. Enter the code below.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.rasa(
                      fontSize: 16,
                      height: 1.22,
                      fontWeight: FontWeight.normal,
                      color: textDarkPurple,
                    ),
                  ),
                ),

                // =========================================================================
                // 4. ENAM KOTAK INPUT DIGIT OTP (KOTAK 46 x 55, RADIUS 10)
                // =========================================================================
                Positioned(
                  top: 425,
                  left: 33.5,
                  width: 326,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(6, (index) {
                      return Container(
                        width: 46,
                        height: 55,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: boxBorderColor, width: 1.2),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Center(
                          child: TextField(
                            controller: _otpControllers[index],
                            focusNode: _otpFocusNodes[index],
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(1),
                            ],
                            textAlign: TextAlign.center,
                            maxLength: 1,
                            onTap: () {
                              setState(() {
                                _activeOtpIndex = index;
                                _isKeyboardOpen = true;
                              });
                            },
                            style: pochaevskFont(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF222222),
                            ),
                            decoration: const InputDecoration(
                              counterText: '',
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.zero,
                            ),
                            onChanged: (value) {
                              if (value.isNotEmpty && index < 5) {
                                _activeOtpIndex = index + 1;
                                _otpFocusNodes[_activeOtpIndex].requestFocus();
                              } else if (value.isEmpty && index > 0) {
                                _activeOtpIndex = index - 1;
                                _otpFocusNodes[_activeOtpIndex].requestFocus();
                              }
                            },
                          ),
                        ),
                      );
                    }),
                  ),
                ),

                // =========================================================================
                // 5. TEKS "Didn't receive any code? Resend"
                // =========================================================================
                Positioned(
                  top: 555,
                  left: 33.5,
                  width: 326,
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        "Didn't receive any code? ",
                        style: pochaevskFont(
                          fontSize: 15,
                          color: const Color(0xFF333333),
                        ),
                      ),
                      GestureDetector(
                        onTap: () async {
                          for (final c in _otpControllers) {
                            c.clear();
                          }
                          _otpFocusNodes.first.requestFocus();
                          _startTimer();
                          String msg = 'Kode OTP baru dikirim!';
                          Color bg = const Color(0xFF52086B);
                          if (widget.email != null) {
                            final res = await ApiService.sendPasswordOtp(
                              email: widget.email!,
                            );
                            msg = res.message;
                            if (!res.ok) bg = const Color(0xFFC62828);
                          }
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(msg),
                              backgroundColor: bg,
                            ),
                          );
                        },
                        child: Text(
                          _remainingSeconds > 0
                              ? 'Resend (00:${_remainingSeconds.toString().padLeft(2, '0')})'
                              : 'Resend Sekarang',
                          style: pochaevskFont(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: linkPurple,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // =========================================================================
                // 6. TOMBOL "Verify" (326 x 55, Solid Purple #B952DD, Radius 16)
                // =========================================================================
                Positioned(
                  top: 630,
                  left: 33.5,
                  child: Container(
                    width: 326,
                    height: 55,
                    decoration: BoxDecoration(
                      color: primaryPurple,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF4A006A), width: 1),
                      boxShadow: [
                        BoxShadow(
                          color: primaryPurple.withValues(alpha: 0.40),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () async {
                          _onCloseKeyboard();
                          final otpCode = _otpControllers.map((c) => c.text.trim()).join();
                          if (_remainingSeconds <= 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Waktu OTP habis, silakan tekan Resend.'),
                                backgroundColor: Color(0xFFC62828),
                              ),
                            );
                            return;
                          }
                          if (otpCode.length < 6) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Harap isi lengkap 6 digit kode OTP.'),
                                backgroundColor: Color(0xFFC62828),
                              ),
                            );
                            return;
                          }
                          if (widget.email != null) {
                            final res = await ApiService.verifyPasswordOtp(
                              email: widget.email!,
                              otp: otpCode,
                            );
                            if (!context.mounted) return;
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
                          _countdownTimer?.cancel();
                          // Menavigasi langsung ke Halaman Reset Password
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ResetPasswordScreen(
                                email: widget.email,
                                otp: otpCode,
                              ),
                            ),
                          );
                        },
                        child: Center(
                          child: Text(
                            'Verify',
                            style: pochaevskFont(
                              fontSize: 22,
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
                if (_isKeyboardOpen)
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Color(0xFFF3ECF9),
                        borderRadius:
                            BorderRadius.vertical(top: Radius.circular(24)),
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x29000000),
                            blurRadius: 12,
                            offset: Offset(0, -3),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 10,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Masukkan Kode OTP',
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: textDarkPurple,
                                ),
                              ),
                              GestureDetector(
                                onTap: _onCloseKeyboard,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF8B29C2),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    'Selesai',
                                    style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          _buildKeyboardGrid(),
                          const SizedBox(height: 6),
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

  Widget _buildKeyboardGrid() {
    final List<String> keys = [
      '1', '2', '3',
      '4', '5', '6',
      '7', '8', '9',
      '', '0', 'delete',
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 2.4,
        crossAxisSpacing: 10,
        mainAxisSpacing: 6,
      ),
      itemCount: keys.length,
      itemBuilder: (context, index) {
        final keyVal = keys[index];
        if (keyVal.isEmpty) {
          return const SizedBox.shrink();
        }
        if (keyVal == 'delete') {
          return Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            elevation: 2,
            shadowColor: const Color(0x1A000000),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: _onDelete,
              child: const Center(
                child: Icon(
                  Icons.backspace_outlined,
                  size: 20,
                  color: Color(0xFF1E1E1E),
                ),
              ),
            ),
          );
        }

        return Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          elevation: 2,
          shadowColor: const Color(0x1A000000),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _onKeyPress(keyVal),
            child: Center(
              child: Text(
                keyVal,
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF1E1E1E),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
