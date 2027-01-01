import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Keypad numerik standar Xema (3 kolom x 4 baris: 1–9, 0, hapus, serta opsi selesai/centang)
/// dengan haptic feedback, dukungan tahan-hapus untuk kosongkan input, dan SafeArea bawah.
class XemaNumericKeypad extends StatelessWidget {
  final ValueChanged<String> onDigit;
  final VoidCallback onDelete;
  final VoidCallback? onClearAll;
  final VoidCallback? onSubmit;
  final bool isSubmitEnabled;
  final EdgeInsetsGeometry padding;
  final double keyHeight;
  final Color backgroundColor;

  const XemaNumericKeypad({
    super.key,
    required this.onDigit,
    required this.onDelete,
    this.onClearAll,
    this.onSubmit,
    this.isSubmitEnabled = true,
    this.padding = const EdgeInsets.fromLTRB(16, 10, 16, 14),
    this.keyHeight = 48,
    this.backgroundColor = const Color(0xFFF3EFF9),
  });

  @override
  Widget build(BuildContext context) {
    final hasSubmit = onSubmit != null;

    return Container(
      color: backgroundColor,
      padding: padding,
      child: SafeArea(
        top: false,
        bottom: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildRow(const ['1', '2', '3']),
            const SizedBox(height: 8),
            _buildRow(const ['4', '5', '6']),
            const SizedBox(height: 8),
            _buildRow(const ['7', '8', '9']),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: hasSubmit
                      ? _buildDeleteKey()
                      : const SizedBox.shrink(),
                ),
                const SizedBox(width: 8),
                Expanded(child: _buildDigitKey('0')),
                const SizedBox(width: 8),
                Expanded(
                  child: hasSubmit ? _buildSubmitKey() : _buildDeleteKey(),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRow(List<String> digits) {
    return Row(
      children: [
        Expanded(child: _buildDigitKey(digits[0])),
        const SizedBox(width: 8),
        Expanded(child: _buildDigitKey(digits[1])),
        const SizedBox(width: 8),
        Expanded(child: _buildDigitKey(digits[2])),
      ],
    );
  }

  Widget _buildDigitKey(String digit) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      elevation: 1.5,
      shadowColor: const Color(0x18000000),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          HapticFeedback.lightImpact();
          onDigit(digit);
        },
        child: SizedBox(
          height: keyHeight,
          child: Center(
            child: Text(
              digit,
              style: GoogleFonts.poppins(
                fontSize: 21,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF2C1647),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDeleteKey() {
    return Material(
      color: const Color(0xFFE7E0F2),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          HapticFeedback.lightImpact();
          onDelete();
        },
        onLongPress: onClearAll == null
            ? null
            : () {
                HapticFeedback.mediumImpact();
                onClearAll!();
              },
        child: SizedBox(
          height: keyHeight,
          child: const Center(
            child: Icon(
              Icons.backspace_outlined,
              size: 21,
              color: Color(0xFF2C1647),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSubmitKey() {
    final enabled = isSubmitEnabled;
    return Material(
      color: enabled ? const Color(0xFF9867C5) : const Color(0xFFD5CCE3),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          HapticFeedback.mediumImpact();
          onSubmit?.call();
        },
        child: SizedBox(
          height: keyHeight,
          child: Center(
            child: Icon(
              Icons.check_rounded,
              size: 24,
              color: enabled ? Colors.white : const Color(0xFF6B5B7B),
            ),
          ),
        ),
      ),
    );
  }
}
