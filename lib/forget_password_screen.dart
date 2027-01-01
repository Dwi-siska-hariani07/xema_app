import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'core/api_service.dart';
import 'core/wallet_service.dart';
import 'verify_otp_screen.dart';

class ForgetPasswordScreen extends StatefulWidget {
  const ForgetPasswordScreen({super.key});

  @override
  State<ForgetPasswordScreen> createState() => _ForgetPasswordScreenState();
}

class _ForgetPasswordScreenState extends State<ForgetPasswordScreen> {
  // Controller nomor handphone
  final TextEditingController _phoneController = TextEditingController(text: '');
  final FocusNode _phoneFocusNode = FocusNode();
  final FocusNode _keyboardFocusNode = FocusNode();

  // State keyboard numerik in-app
  bool isKeyboardOpen = false;
  bool _isSendingOtp = false;

  // Kode Warna Presisi Figma Xema
  final Color primaryPurple = const Color(0xFFA655D9); // #B952DD Tombol Get OTP
  final Color textDarkPurple = const Color(0xFF52086B); // #52086B Judul Forget Password
  final Color textDescription = const Color(0xFF570374); // #570374 Teks instruksi
  final Color inputBorderColor = const Color(0xFFD9D9D9); // #D9D9D9 Border input
  final Color purpleBg50 = const Color(0x808B29C2); // #CA31FF dengan 50% opacity (Figma Ellipse)

  void _onKeyPress(String val) {
    if (_phoneController.text.length >= 15) return;
    setState(() {
      final next = _phoneController.text + val;
      _phoneController.value = TextEditingValue(
        text: next,
        selection: TextSelection.collapsed(offset: next.length),
      );
    });
  }

  void _onDelete() {
    setState(() {
      if (_phoneController.text.isNotEmpty) {
        final next =
            _phoneController.text.substring(0, _phoneController.text.length - 1);
        _phoneController.value = TextEditingValue(
          text: next,
          selection: TextSelection.collapsed(offset: next.length),
        );
      }
    });
  }

  void _onCloseKeyboard() {
    _phoneFocusNode.unfocus();
    setState(() {
      isKeyboardOpen = false;
    });
    _keyboardFocusNode.requestFocus();
  }

  KeyEventResult _handleLaptopKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    final key = event.logicalKey;
    final digitMap = <LogicalKeyboardKey, String>{
      LogicalKeyboardKey.digit0: '0',
      LogicalKeyboardKey.numpad0: '0',
      LogicalKeyboardKey.digit1: '1',
      LogicalKeyboardKey.numpad1: '1',
      LogicalKeyboardKey.digit2: '2',
      LogicalKeyboardKey.numpad2: '2',
      LogicalKeyboardKey.digit3: '3',
      LogicalKeyboardKey.numpad3: '3',
      LogicalKeyboardKey.digit4: '4',
      LogicalKeyboardKey.numpad4: '4',
      LogicalKeyboardKey.digit5: '5',
      LogicalKeyboardKey.numpad5: '5',
      LogicalKeyboardKey.digit6: '6',
      LogicalKeyboardKey.numpad6: '6',
      LogicalKeyboardKey.digit7: '7',
      LogicalKeyboardKey.numpad7: '7',
      LogicalKeyboardKey.digit8: '8',
      LogicalKeyboardKey.numpad8: '8',
      LogicalKeyboardKey.digit9: '9',
      LogicalKeyboardKey.numpad9: '9',
    };

    if (digitMap.containsKey(key)) {
      if (!isKeyboardOpen) {
        setState(() => isKeyboardOpen = true);
      }
      _onKeyPress(digitMap[key]!);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.backspace ||
        key == LogicalKeyboardKey.delete) {
      _onDelete();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      _handleGetOtp();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Future<void> _handleGetOtp() async {
    if (_isSendingOtp) return;
    _phoneFocusNode.unfocus();
    setState(() => isKeyboardOpen = false);
    final phoneErr = WalletService.validateProviderPhone(_phoneController.text);
    if (phoneErr != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              phoneErr,
              style: GoogleFonts.poppins(fontSize: 12.5),
            ),
            backgroundColor: const Color(0xFFC62828),
          ),
        );
      return;
    }

    setState(() => _isSendingOtp = true);
    final normalizedPhone =
        WalletService.normalizePhoneDigits(_phoneController.text);
    final res = await ApiService.sendPasswordOtp(phone: normalizedPhone);
    if (!mounted) return;
    setState(() => _isSendingOtp = false);

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            res.message,
            style: GoogleFonts.poppins(fontSize: 12.5),
          ),
          backgroundColor:
              res.ok ? const Color(0xFF28A745) : const Color(0xFFC62828),
        ),
      );

    if (res.ok && res.email != null && res.email!.isNotEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => VerifyOtpScreen(
            email: res.email,
            maskedEmail: res.maskedEmail,
          ),
        ),
      );
    }
  }

  @override
  void dispose() {
    _keyboardFocusNode.dispose();
    _phoneFocusNode.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: false,
      body: Focus(
        focusNode: _keyboardFocusNode,
        autofocus: true,
        onKeyEvent: _handleLaptopKeyEvent,
        child: SizedBox(
        width: size.width,
        height: size.height,
        child: FittedBox(
          fit: BoxFit.fill,
          alignment: Alignment.center,
          child: SizedBox(
            // Mengunci kanvas presisi 100% Figma node #60:14 (393 x 852)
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
                      isKeyboardOpen ? -160 : 0,
                      0,
                    ),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        // =============================================================
                        // 1. ELEMEN FIGMA: LENGKUNGAN UNGU KIRI ATAS (Ellipse 14)
                // Relatif Figma: x=-232, y=-248, w=541, h=544, Blur=4
                // =============================================================
                Positioned(
                  left: -232,
                  top: -248,
                  width: 541,
                  height: 544,
                  child: ImageFiltered(
                    imageFilter: ui.ImageFilter.blur(sigmaX: 4.0, sigmaY: 4.0),
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: purpleBg50,
                      ),
                    ),
                  ),
                ),

                // =============================================================
                // 2. ELEMEN FIGMA: LENGKUNGAN UNGU KANAN BAWAH (Ellipse 15)
                // Relatif Figma: x=49, y=708, w=594, h=619, Blur=4
                // =============================================================
                Positioned(
                  left: 49,
                  top: 708,
                  width: 594,
                  height: 619,
                  child: ImageFiltered(
                    imageFilter: ui.ImageFilter.blur(sigmaX: 4.0, sigmaY: 4.0),
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: purpleBg50,
                      ),
                    ),
                  ),
                ),

                // =============================================================
                // 3. HEADER: TOMBOL KEMBALI (<) DAN JUDUL "Forget Password"
                // Posisi presisi Figma: x=10, y=57
                // =============================================================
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
                            'Forget Password',
                            style: GoogleFonts.pochaevsk(
                              fontSize: 32,
                              fontWeight: FontWeight.normal,
                              color: textDarkPurple,
                              shadows: [
                                const BoxShadow(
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

                // =============================================================
                // 4. ILUSTRASI KARTUN TENGAH (Figma node #101:19)
                // =============================================================
                Positioned(
                  top: 135,
                  left: (393 - 330) / 2,
                  width: 330,
                  height: 250,
                  child: Image.asset(
                    'assets/images/forgot_password_illustration.png',
                    fit: BoxFit.contain,
                  ),
                ),

                // =============================================================
                // 5. TEKS DESKRIPSI (Figma node #60:18)
                // Posisi presisi: top=400, left=16, width=362
                // =============================================================
                Positioned(
                  top: 400,
                  left: 16,
                  width: 362,
                  child: Text(
                    'Masukkan nomor HP yang terdaftar. Kode OTP 6 digit akan dikirim ke email yang terhubung dengan akun Anda.',
                    style: GoogleFonts.rasa(
                      fontSize: 18,
                      height: 1.25,
                      fontWeight: FontWeight.normal,
                      color: textDescription,
                    ),
                  ),
                ),

                // =============================================================
                // 6. INPUT NOMOR HANDPHONE (Figma Rectangle 42, node #60:25)
                // Posisi presisi: top=482, left=18, width=357, height=61, radius=15
                // Input nomor handphone dengan keyboard numerik
                // =============================================================
                Positioned(
                  top: 482,
                  left: 18,
                  width: 357,
                  height: 61,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: inputBorderColor,
                        width: 1.2,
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
                          Icons.phone_outlined,
                          size: 24,
                          color: Color(0xFF1E1E1E),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: TextField(
                            controller: _phoneController,
                            focusNode: _phoneFocusNode,
                            readOnly: true,
                            showCursor: true,
                            keyboardType: TextInputType.number,
                            keyboardAppearance: Brightness.light,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(15),
                            ],
                            onTap: () {
                              setState(() => isKeyboardOpen = true);
                              _keyboardFocusNode.requestFocus();
                            },
                            onSubmitted: (_) => _handleGetOtp(),
                            style: GoogleFonts.pochaevsk(
                              fontSize: 18,
                              color: const Color(0xFF1E1E1E),
                              fontWeight: FontWeight.normal,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Phone number',
                              hintStyle: GoogleFonts.pochaevsk(
                                fontSize: 18,
                                color: const Color(0xFFB0B0B0),
                              ),
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // =============================================================
                // 7. TOMBOL "Get OTP" (Figma Rectangle 23 + Text, node #60:16)
                // Posisi presisi: top=619, left=36, width=326, height=55, radius=15
                // =============================================================
                Positioned(
                  top: 619,
                  left: 36,
                  width: 326,
                  height: 55,
                  child: GestureDetector(
                    onTap: _isSendingOtp ? null : _handleGetOtp,
                    child: Container(
                      decoration: BoxDecoration(
                        color: primaryPurple,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: const Color(0xFF1C0823),
                          width: 1.0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: primaryPurple.withValues(alpha: 0.40),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Center(
                        child: _isSendingOtp
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                'Get OTP',
                                style: GoogleFonts.poppins(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                  ),
                ),

                Positioned(
                  top: 682,
                  left: 36,
                  width: 326,
                  height: 36,
                  child: IgnorePointer(
                    child: Center(
                      child: Text(
                        'Reset Password via Email',
                        style: GoogleFonts.poppins(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: textDarkPurple.withValues(alpha: 0.45),
                        ),
                      ),
                    ),
                  ),
                ),
                      ],
                    ),
                  ),
                ),

                // =============================================================
                // 8. KEYBOARD NUMERIK IN-APP UNTUK MENGISI NOMOR HP
                // =============================================================
                if (isKeyboardOpen)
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
                          horizontal: 24, vertical: 10),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  'Masukkan Nomor Telepon',
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: textDarkPurple,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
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
      ),
    );
  }

  // ============================================================================
  // GRID TOMBOL KEYBOARD NUMERIK (1 - 9, 0, Backspace)
  // ============================================================================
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
