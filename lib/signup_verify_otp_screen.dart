import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'core/api_service.dart';
import 'profile_screen.dart';

class SignupVerifyOtpScreen extends StatefulWidget {
  final String email;
  final bool useEmailOtp;
  final Future<void> Function(String pin, String name, String address)
      onComplete;

  const SignupVerifyOtpScreen({
    super.key,
    required this.email,
    this.useEmailOtp = false,
    required this.onComplete,
  });

  @override
  State<SignupVerifyOtpScreen> createState() => _SignupVerifyOtpScreenState();
}

class _SignupVerifyOtpScreenState extends State<SignupVerifyOtpScreen> {
  static const _demoOtp = '123456';
  String _otpCode = '';
  int _remainingSeconds = 60;
  bool _isVerifying = false;
  Timer? _countdownTimer;
  final FocusNode _keyboardFocusNode = FocusNode();

  final Color textDarkPurple = const Color(0xFF52086B);
  final Color textDescription = const Color(0xFF570374);
  final Color boxBorderColor = const Color(0xFFD9D9D9);
  final Color linkPurple = const Color(0xFFCA31FF);
  final Color keyBgColor = const Color(0xFFD9D9D9);
  final Color keyTextColor = const Color(0xFF000000);

  @override
  void initState() {
    super.initState();
    _startTimer();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _keyboardFocusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _keyboardFocusNode.dispose();
    super.dispose();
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

  String _formatTimer(int seconds) {
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  void _showNotice(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.poppins(fontSize: 13)),
        backgroundColor: isError ? const Color(0xFFC62828) : textDarkPurple,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _onKeyPress(String val) {
    if (_remainingSeconds <= 0) {
      _showNotice(
        'Batas waktu OTP habis. Klik Resend untuk kirim ulang.',
        isError: true,
      );
      return;
    }
    if (_otpCode.length < 6) {
      HapticFeedback.lightImpact();
      setState(() => _otpCode += val);
    }
  }

  void _onDelete() {
    if (_otpCode.isNotEmpty) {
      HapticFeedback.lightImpact();
      setState(() => _otpCode = _otpCode.substring(0, _otpCode.length - 1));
    }
  }

  Future<void> _onResend() async {
    setState(() => _otpCode = '');
    _startTimer();
    if (!widget.useEmailOtp) {
      _showNotice('Waktu kode demo diperbarui. Gunakan $_demoOtp.');
      return;
    }
    final res = await ApiService.sendSignupOtp(widget.email);
    if (!mounted) return;
    _showNotice(res.message, isError: !res.ok);
  }

  Future<void> _onSubmit() async {
    if (_isVerifying) return;
    if (_remainingSeconds <= 0) {
      _showNotice(
        'Waktu OTP sudah habis. Tekan Resend untuk mendapatkan kode baru.',
        isError: true,
      );
      return;
    }
    if (_otpCode.length < 6) {
      _showNotice('Harap isi lengkap 6 digit kode OTP.', isError: true);
      return;
    }

    if (widget.useEmailOtp) {
      setState(() => _isVerifying = true);
      final res = await ApiService.verifySignupOtp(
        email: widget.email,
        otp: _otpCode,
      );
      if (!mounted) return;
      setState(() => _isVerifying = false);
      if (!res.ok) {
        setState(() => _otpCode = '');
        _showNotice(res.message, isError: true);
        return;
      }
    } else if (_otpCode != _demoOtp) {
      setState(() => _otpCode = '');
      _showNotice('Kode demo salah. Coba lagi.', isError: true);
      return;
    }

    _countdownTimer?.cancel();
    Navigator.pushReplacement<void, void>(
      context,
      MaterialPageRoute(
        builder: (_) => ProfileScreen(
          email: widget.email,
          onComplete: widget.onComplete,
        ),
      ),
    );
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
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
      _onSubmit();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final bool isExpired = _remainingSeconds <= 0;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Focus(
        focusNode: _keyboardFocusNode,
        autofocus: true,
        onKeyEvent: _handleKeyEvent,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => _keyboardFocusNode.requestFocus(),
          child: SizedBox(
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
                                style: GoogleFonts.pochaevsk(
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
                    Positioned(
                      top: 105,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Image.asset(
                          'assets/images/figma_verify_otp_illustration_exact.png',
                          width: 340,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 350,
                      left: 24,
                      right: 24,
                      child: Column(
                        children: [
                          Text(
                            widget.useEmailOtp
                                ? 'Masukkan kode OTP 6 digit yang telah dikirim ke ${widget.email}.'
                                : 'Masukkan kode demo $_demoOtp. Verifikasi email dilakukan setelah membuat PIN.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.rasa(
                              fontSize: 16.5,
                              height: 1.25,
                              color: textDescription,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isExpired
                                  ? const Color(0xFFFFEBEE)
                                  : const Color(0xFFF6E7FF),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              isExpired
                                  ? 'Waktu OTP habis — silakan tekan Resend'
                                  : 'Batas waktu aktif: ${_formatTimer(_remainingSeconds)}',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isExpired
                                    ? const Color(0xFFC62828)
                                    : textDarkPurple,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      top: 432,
                      left: 20,
                      right: 20,
                      child: GestureDetector(
                        onTap: () => _keyboardFocusNode.requestFocus(),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: List.generate(6, (index) {
                            final bool hasChar = index < _otpCode.length;
                            final bool isCurrent = index == _otpCode.length;
                            final String char = hasChar ? _otpCode[index] : '';

                            return Container(
                              width: 48,
                              height: 58,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: hasChar || isCurrent
                                      ? const Color(0xFFCA31FF)
                                      : boxBorderColor,
                                  width: hasChar || isCurrent ? 1.8 : 1.2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.04),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                char,
                                style: GoogleFonts.pochaevsk(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF222222),
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 508,
                      left: 0,
                      right: 0,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              "Didn't receive any code? ",
                              style: GoogleFonts.pochaevsk(
                                fontSize: 15,
                                color: textDescription,
                              ),
                            ),
                            GestureDetector(
                              onTap: _onResend,
                              child: Text(
                                isExpired
                                    ? 'Resend Sekarang'
                                    : 'Resend (${_formatTimer(_remainingSeconds)})',
                                style: GoogleFonts.pochaevsk(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: linkPurple,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 24,
                      left: 18,
                      right: 18,
                      child: Column(
                        children: [
                          _buildKeyboardRow([
                            _KeyData(label: '1', onTap: () => _onKeyPress('1')),
                            _KeyData(label: '2', onTap: () => _onKeyPress('2')),
                            _KeyData(label: '3', onTap: () => _onKeyPress('3')),
                            _KeyData(label: '—', onTap: () {}),
                          ]),
                          const SizedBox(height: 12),
                          _buildKeyboardRow([
                            _KeyData(label: '4', onTap: () => _onKeyPress('4')),
                            _KeyData(label: '5', onTap: () => _onKeyPress('5')),
                            _KeyData(label: '6', onTap: () => _onKeyPress('6')),
                            _KeyData(
                                icon: Icons.space_bar_rounded, onTap: () {}),
                          ]),
                          const SizedBox(height: 12),
                          _buildKeyboardRow([
                            _KeyData(label: '7', onTap: () => _onKeyPress('7')),
                            _KeyData(label: '8', onTap: () => _onKeyPress('8')),
                            _KeyData(label: '9', onTap: () => _onKeyPress('9')),
                            _KeyData(
                              icon: Icons.backspace_outlined,
                              onTap: _onDelete,
                            ),
                          ]),
                          const SizedBox(height: 12),
                          _buildKeyboardRow([
                            _KeyData(label: ',', onTap: () {}),
                            _KeyData(label: '0', onTap: () => _onKeyPress('0')),
                            _KeyData(label: '.', onTap: () {}),
                            _KeyData(
                              icon: Icons.check_rounded,
                              onTap: _onSubmit,
                              isAction: true,
                              isHighlighted: _otpCode.length == 6 && !isExpired,
                            ),
                          ]),
                        ],
                      ),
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

  Widget _buildKeyboardRow(List<_KeyData> keys) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: keys.map((k) {
        return GestureDetector(
          onTap: k.onTap,
          child: Container(
            width: 78,
            height: 48,
            decoration: BoxDecoration(
              color: k.isHighlighted
                  ? const Color(0xFFCA31FF)
                  : (k.isAction ? const Color(0xFFD0D0D0) : keyBgColor),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: k.icon != null
                ? Icon(
                    k.icon,
                    size: 22,
                    color: k.isHighlighted ? Colors.white : keyTextColor,
                  )
                : Text(
                    k.label ?? '',
                    style: GoogleFonts.poppins(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      color: keyTextColor,
                    ),
                  ),
          ),
        );
      }).toList(),
    );
  }
}

class _KeyData {
  final String? label;
  final IconData? icon;
  final VoidCallback onTap;
  final bool isAction;
  final bool isHighlighted;

  _KeyData({
    this.label,
    this.icon,
    required this.onTap,
    this.isAction = false,
    this.isHighlighted = false,
  });
}
