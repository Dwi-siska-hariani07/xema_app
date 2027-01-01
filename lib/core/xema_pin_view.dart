import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../forget_password_screen.dart';
import '../login_screen.dart';
import 'api_service.dart';
import 'app_icons.dart';
import 'firebase_service.dart';
import 'wallet_service.dart';

/// Komponen Konfirmasi PIN terpusat agar bentuk keypad, ukuran tombol,
/// dukungan keyboard laptop, serta logika validasi PIN seragam di seluruh aplikasi.
class XemaPinView extends StatefulWidget {
  final String title;
  final String subtitle;
  final bool isSetupPin;
  final bool saveSetupPin;
  final bool showWrongPinNotice;
  final bool showDigitsInDots;
  final VoidCallback onBack;
  final ValueChanged<String> onPinSuccess;
  /// Endpoints that verify the PIN and settle in a single request.
  final Future<void> Function(String pin)? submitTransaction;
  final VoidCallback? onForgotPin;

  const XemaPinView({
    super.key,
    this.title = 'Konfirmasi PIN',
    this.subtitle = 'Masukkan 6-digit PIN Transaksi kamu',
    this.isSetupPin = false,
    this.saveSetupPin = true,
    this.showWrongPinNotice = false,
    this.showDigitsInDots = true,
    required this.onBack,
    required this.onPinSuccess,
    this.submitTransaction,
    this.onForgotPin,
  });

  @override
  State<XemaPinView> createState() => _XemaPinViewState();
}

class _XemaPinViewState extends State<XemaPinView> {
  final FocusNode _keyboardFocusNode = FocusNode();
  String _pin = '';
  String? _errorMessage;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _keyboardFocusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  void _addDigit(String digit) {
    if (_isSubmitting || _pin.length >= 6) return;
    HapticFeedback.lightImpact();
    setState(() {
      _errorMessage = null;
      _pin += digit;
    });

    if (_pin.length == 6 && !widget.isSetupPin) {
      Future.delayed(const Duration(milliseconds: 280), () {
        if (mounted && _pin.length == 6 && !_isSubmitting) {
          _submitPin();
        }
      });
    }
  }

  void _deleteDigit() {
    if (_isSubmitting || _pin.isEmpty) return;
    HapticFeedback.lightImpact();
    setState(() {
      _errorMessage = null;
      _pin = _pin.substring(0, _pin.length - 1);
    });
  }

  Future<void> _submitPin() async {
    if (_isSubmitting) return;
    if (_pin.length < 6) {
      setState(() {
        _errorMessage = 'Masukkan lengkap 6 digit PIN.';
      });
      return;
    }

    if (widget.isSetupPin) {
      _isSubmitting = true;
      if (widget.saveSetupPin) WalletService.setUserPin(_pin);
      widget.onPinSuccess(_pin);
      return;
    }

    if (WalletService.isPinBlockedNotifier.value) {
      _showBlockedVerificationDialog();
      return;
    }

    final pin = _pin;
    setState(() => _isSubmitting = true);
    String? error;
    var wrongPin = false;
    try {
      final submit = widget.submitTransaction;
      if (submit != null) {
        await submit(pin);
        if (!mounted) return;
        WalletService.unblockPin();
        widget.onPinSuccess(pin);
        return;
      }
      final useServer =
          FirebaseService.currentUser != null || ApiService.authToken != null;
      final valid = useServer
          ? await ApiService.verifyTransactionPin(pin)
          : WalletService.verifyPinWithLimit(pin);
      if (useServer && !valid) {
        WalletService.failedPinAttemptsNotifier.value++;
        WalletService.isPinBlockedNotifier.value =
            WalletService.failedPinAttemptsNotifier.value >=
                WalletService.maxPinAttempts;
      } else if (useServer && valid) {
        WalletService.unblockPin();
      }
      wrongPin = !valid;
      if (wrongPin) {
        final attempts = WalletService.failedPinAttemptsNotifier.value;
        final limit = WalletService.maxPinAttempts;
        error = widget.showWrongPinNotice
            ? 'PIN salah'
            : 'PIN Anda salah ($attempts/$limit).';
      }
    } catch (e) {
      error = e is StateError
          ? e.message.toString()
          : 'PIN belum bisa diperiksa. Periksa koneksi dan coba lagi.';
    }
    if (!mounted) return;
    if (error != null) {
      HapticFeedback.heavyImpact();
      setState(() {
        _errorMessage = error;
        _pin = '';
        _isSubmitting = false;
      });
      if (wrongPin && widget.showWrongPinNotice) {
        ScaffoldMessenger.maybeOf(context)
          ?..removeCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('PIN salah. Masukkan kembali PIN transaksi kamu.'),
              backgroundColor: Color(0xFFB3261E),
            ),
          );
      }
      if (wrongPin && WalletService.isPinBlockedNotifier.value) {
        _showBlockedVerificationDialog();
      }
      return;
    }

    HapticFeedback.mediumImpact();
    widget.onPinSuccess(pin);
  }

  Future<void> _showBlockedVerificationDialog() async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.lock_person_rounded,
                color: Color(0xFFC62828), size: 28),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Akun Diblokir Sementara',
                style: GoogleFonts.poppins(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFFC62828),
                ),
              ),
            ),
          ],
        ),
        content: Text(
          'Anda telah salah memasukkan PIN sebanyak 3 kali. Demi keamanan, silakan verifikasi akun Anda ulang untuk membuka blokir.',
          style: GoogleFonts.poppins(fontSize: 13, color: Colors.black87),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogCtx);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ForgetPasswordScreen(),
                ),
              );
            },
            child: Text(
              'Verifikasi OTP / Reset',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                color: const Color(0xFF7E51B3),
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF9867C5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () async {
              await WalletService.signOutSession();
              if (!dialogCtx.mounted) return;
              Navigator.pop(dialogCtx);
              if (!mounted) return;
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
            child: Text(
              'Verifikasi Akun Ulang',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ],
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
      _addDigit(digitMap[key]!);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.backspace ||
        key == LogicalKeyboardKey.delete) {
      _deleteDigit();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      _submitPin();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Focus(
        focusNode: _keyboardFocusNode,
        autofocus: true,
        onKeyEvent: _handleKeyEvent,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => _keyboardFocusNode.requestFocus(),
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: ConstrainedBox(
                    constraints:
                        BoxConstraints(minHeight: constraints.maxHeight),
                    child: IntrinsicHeight(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          children: [
                            const SizedBox(height: 12),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: InkWell(
                                onTap: _isSubmitting ? null : widget.onBack,
                                borderRadius: BorderRadius.circular(24),
                                child: AppIcons.buildImageOrIcon(
                                  AppIcons.icBackCircle,
                                  width: 44,
                                  height: 44,
                                  fallbackIcon:
                                      Icons.arrow_circle_left_outlined,
                                  fallbackColor: const Color(0xFF2C1647),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Container(
                              width: 78,
                              height: 78,
                              decoration: BoxDecoration(
                                color: const Color(0xFF2C1647),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x22000000),
                                    blurRadius: 10,
                                    offset: Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: const Center(
                                child: Icon(
                                  Icons.vpn_key_rounded,
                                  color: Color(0xFF9867C5),
                                  size: 40,
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),
                            Text(
                              widget.title,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.rasa(
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF2C1647),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              widget.subtitle,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.robotoSlab(
                                fontSize: 14,
                                color: const Color(0xFF555555),
                              ),
                            ),
                            const SizedBox(height: 30),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(6, (idx) {
                                final isFilled = idx < _pin.length;
                                return AnimatedContainer(
                                  duration: const Duration(milliseconds: 120),
                                  margin:
                                      EdgeInsets.only(right: idx < 5 ? 16 : 0),
                                  width: 28,
                                  height: 38,
                                  alignment: Alignment.center,
                                  child: isFilled
                                      ? (widget.showDigitsInDots
                                          ? Text(
                                              _pin[idx],
                                              style: GoogleFonts.poppins(
                                                fontSize: 28,
                                                fontWeight: FontWeight.bold,
                                                color: const Color(0xFF2C1647),
                                              ),
                                            )
                                          : Container(
                                              width: 18,
                                              height: 18,
                                              decoration: const BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: Color(0xFF9867C5),
                                              ),
                                            ))
                                      : Container(
                                          width: 18,
                                          height: 18,
                                          decoration: const BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: Color(0xFFD9D9D9),
                                          ),
                                        ),
                                );
                              }),
                            ),
                            if (_errorMessage != null) ...[
                              const SizedBox(height: 14),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFEBEE),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  _errorMessage!,
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: const Color(0xFFC62828),
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 22),
                            GestureDetector(
                              onTap: widget.onForgotPin ??
                                  () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            const ForgetPasswordScreen(),
                                      ),
                                    );
                                  },
                              child: Text(
                                'Lupa PIN?',
                                style: GoogleFonts.robotoSlab(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF7E51B3),
                                ),
                              ),
                            ),
                            const Spacer(),
                            _buildStandardKeypad(),
                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStandardKeypad() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildKeyRow(['1', '2', '3']),
          const SizedBox(height: 18),
          _buildKeyRow(['4', '5', '6']),
          const SizedBox(height: 18),
          _buildKeyRow(['7', '8', '9']),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _pin.length == 6
                  ? SizedBox(
                      width: 68,
                      height: 58,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(29),
                        onTap: _deleteDigit,
                        child: const Center(
                          child: Icon(
                            Icons.backspace_outlined,
                            size: 24,
                            color: Color(0xFF555555),
                          ),
                        ),
                      ),
                    )
                  : const SizedBox(width: 68, height: 58),
              _buildDigitKey('0'),
              _buildActionKey(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKeyRow(List<String> digits) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: digits.map(_buildDigitKey).toList(),
    );
  }

  Widget _buildDigitKey(String digit) {
    return SizedBox(
      width: 68,
      height: 58,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(29),
          onTap: () => _addDigit(digit),
          child: Center(
            child: Text(
              digit,
              style: GoogleFonts.robotoSlab(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF2C1647),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionKey() {
    final bool isComplete = _pin.length == 6;
    return SizedBox(
      key: const ValueKey('pin_action_button'),
      width: 68,
      height: 58,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(29),
          onTap: isComplete ? _submitPin : _deleteDigit,
          child: Center(
            child: isComplete
                ? Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: Color(0xFF9867C5),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x509867C5),
                          blurRadius: 8,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 26,
                    ),
                  )
                : const Icon(
                    Icons.backspace_outlined,
                    size: 26,
                    color: Color(0xFF2C1647),
                  ),
          ),
        ),
      ),
    );
  }
}
