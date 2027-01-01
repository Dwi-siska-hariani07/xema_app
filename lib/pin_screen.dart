import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'beranda_screen.dart';
import 'core/api_service.dart';
import 'core/firebase_service.dart';
import 'core/wallet_service.dart';
import 'core/xema_pin_view.dart';

class PinScreen extends StatefulWidget {
  final Future<void> Function(String pin) onComplete;
  final VoidCallback? onFinished;

  const PinScreen({
    super.key,
    required this.onComplete,
    this.onFinished,
  });

  @override
  State<PinScreen> createState() => _PinScreenState();
}

Future<void> openFirebasePinFlow(BuildContext context, String provider) async {
  ApiService.authToken = null;
  await FirebaseService.requireVerifiedEmail();
  final status = await ApiService.syncFirebaseSession(authProvider: provider);
  if (!context.mounted) return;
  if (status == 'success') {
    Navigator.of(context).pushAndRemoveUntil<void>(
      MaterialPageRoute(builder: (_) => const BerandaScreen()),
      (_) => false,
    );
    return;
  }
  if (status != 'pin_setup') {
    throw StateError('Status PIN tidak bisa diperiksa. Silakan login kembali.');
  }

  String? collectedPhone;
  final currentPhone = FirebaseService.currentUser?.phoneNumber?.trim() ?? '';
  if (currentPhone.isEmpty && WalletService.userPhone.trim().isEmpty) {
    collectedPhone = await promptPhoneForGoogleUser(context);
    if (!context.mounted) return;
  }

  await Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => PinScreen(
        onComplete: (pin) async {
          if (await ApiService.syncFirebaseSession(
                  pin: pin,
                  phone: collectedPhone,
                  authProvider: provider) !=
              'success') {
            throw StateError('PIN belum bisa dikonfirmasi.');
          }
          if (collectedPhone != null && collectedPhone.isNotEmpty) {
            WalletService.setUserProfile(phone: collectedPhone);
          }
        },
      ),
    ),
  );
}

Future<String?> promptPhoneForGoogleUser(
  BuildContext context, {
  String confirmLabel = 'Simpan & Lanjut PIN',
}) async {
  final phoneCtrl = TextEditingController();
  String? errorText;
  final result = await showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        title: Text(
          'Lengkapi Nomor HP',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 17),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Akun Google tidak menyertakan nomor HP otomatis. Masukkan nomor HP aktif kamu untuk akun Xema.',
              style: GoogleFonts.poppins(fontSize: 12.5),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                hintText: 'Contoh: 085123456789',
                errorText: errorText,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF9867C5),
            ),
            onPressed: () {
              final normalized =
                  WalletService.normalizePhoneDigits(phoneCtrl.text);
              final err = WalletService.validateProviderPhone(normalized);
              if (err != null) {
                setDialogState(() => errorText = err);
                return;
              }
              Navigator.pop(ctx, normalized);
            },
            child: Text(
              confirmLabel,
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    ),
  );
  phoneCtrl.dispose();
  return result;
}

class _PinScreenState extends State<PinScreen> {
  bool _showSuccessPopup = false;
  bool _isSubmitting = false;
  String? _firstPin;
  String? _error;
  int _attempt = 0;

  Future<void> _submitPin(String pin) async {
    if (_isSubmitting || _showSuccessPopup) return;
    if (_firstPin == null) {
      setState(() {
        _firstPin = pin;
        _error = null;
        _attempt++;
      });
      return;
    }
    if (_firstPin != pin) {
      setState(() {
        _firstPin = null;
        _error = 'Kedua PIN berbeda. Buat kembali PIN kamu.';
        _attempt++;
      });
      return;
    }

    setState(() {
      _error = null;
      _isSubmitting = true;
    });
    try {
      await widget.onComplete(pin);
      if (!mounted) return;
      WalletService.setUserPin(pin);
      setState(() => _showSuccessPopup = true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e is StateError
            ? e.message.toString()
            : FirebaseService.mapAuthError(e);
        _attempt++;
      });
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _onGoToHome() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const BerandaScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isSubmitting,
      child: Stack(
        children: [
          XemaPinView(
            key: ValueKey(_attempt),
            title: _firstPin == null ? 'Buat PIN' : 'Ulangi PIN',
            subtitle: _error ?? 'Gunakan 6 digit untuk PIN transaksi',
            isSetupPin: true,
            saveSetupPin: false,
            onBack: () {
              if (!_isSubmitting) Navigator.pop(context);
            },
            onPinSuccess: _submitPin,
            onForgotPin: () {
              if (!_isSubmitting) Navigator.pop(context);
            },
          ),
          if (_isSubmitting)
            const Positioned.fill(
              child: ColoredBox(
                color: Colors.black26,
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
          if (_showSuccessPopup)
            Positioned.fill(
              child: Material(
                color: const Color(0xFFE8E8E8).withValues(alpha: 0.85),
                child: Center(
                  child: Container(
                    width: 295,
                    height: 275,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 24,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 68,
                          height: 68,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFF9867C5),
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            size: 44,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Berhasil',
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1E1E1E),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          widget.onFinished == null
                              ? 'Akun Xema siap digunakan.'
                              : 'PIN transaksi diperbarui.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            fontSize: 12.5,
                            color: const Color(0xFF555555),
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: 190,
                          height: 44,
                          child: ElevatedButton(
                            onPressed: widget.onFinished ?? _onGoToHome,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFAD84D4),
                              shape: RoundedRectangle100PercentBorder(),
                              elevation: 0,
                            ),
                            child: Text(
                              widget.onFinished == null
                                  ? 'Ke Beranda'
                                  : 'Selesai',
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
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
        ],
      ),
    );
  }
}

class RoundedRectangle100PercentBorder extends RoundedRectangleBorder {
  RoundedRectangle100PercentBorder()
      : super(borderRadius: BorderRadius.circular(100));
}
