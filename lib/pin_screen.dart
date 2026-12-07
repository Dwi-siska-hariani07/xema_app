import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'beranda_screen.dart';
import 'core/xema_pin_view.dart';

class PinScreen extends StatefulWidget {
  const PinScreen({super.key});

  @override
  State<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends State<PinScreen> {
  bool _showSuccessPopup = false;

  void _onGoToHome() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const BerandaScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        XemaPinView(
          title: 'Konfirmasi PIN',
          subtitle: 'Buat 6-digit PIN Transaksi untuk akun kamu',
          isSetupPin: true,
          onBack: () => Navigator.pop(context),
          onPinSuccess: (_) {
            setState(() => _showSuccessPopup = true);
          },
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
                          color: Color(0xFFCA30FE),
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          size: 44,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Successfull',
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF1E1E1E),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Your account is successfully\ncreated.',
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
                          onPressed: _onGoToHome,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFB952DD),
                            shape: RoundedRectangle100PercentBorder(),
                            elevation: 0,
                          ),
                          child: Text(
                            'Go to home',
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
    );
  }
}

class RoundedRectangle100PercentBorder extends RoundedRectangleBorder {
  RoundedRectangle100PercentBorder()
      : super(borderRadius: BorderRadius.circular(100));
}
