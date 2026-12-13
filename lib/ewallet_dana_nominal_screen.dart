import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'core/wallet_service.dart';
import 'ewallet_dana_confirm_screen.dart';

class EwalletDanaNominalScreen extends StatefulWidget {
  final String phoneNumber;
  final String merchantName;
  final String merchantIconPath;
  final String recipientMaskedName;

  const EwalletDanaNominalScreen({
    super.key,
    required this.phoneNumber,
    this.merchantName = 'DANA',
    this.merchantIconPath = 'assets/images/ewallet_dana_icon.png',
    this.recipientMaskedName = '',
  });

  @override
  State<EwalletDanaNominalScreen> createState() =>
      _EwalletDanaNominalScreenState();
}

class _EwalletDanaNominalScreenState extends State<EwalletDanaNominalScreen> {
  final TextEditingController _nominalController = TextEditingController();
  String _rawNominal = '';

  @override
  void dispose() {
    _nominalController.dispose();
    super.dispose();
  }

  String _formatDigits(String raw) {
    if (raw.isEmpty) return '';
    final number = int.tryParse(raw);
    if (number == null) return raw;
    return WalletService.formatRupiah(number);
  }

  void _onNominalChanged(String value) {
    var digits = value.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('0')) {
      digits = digits.replaceFirst(RegExp(r'^0+'), '');
    }
    if (digits.length > 10) {
      digits = digits.substring(0, 10);
    }
    final formatted = _formatDigits(digits);
    setState(() {
      _rawNominal = digits;
    });
    if (_nominalController.text != formatted) {
      _nominalController.value = TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    }
  }

  void _openConfirmPopup() {
    FocusScope.of(context).unfocus();
    final nominalInt = int.tryParse(_rawNominal) ?? 0;
    if (nominalInt < 10000) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.fromLTRB(20, 0, 20, 88),
            content: Text(
              'Minimal top up ${widget.merchantName} adalah Rp 10.000.',
              style: GoogleFonts.poppins(fontSize: 12.5),
            ),
            backgroundColor: const Color(0xFFC62828),
          ),
        );
      return;
    }
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    final formattedValue = _formatDigits(_rawNominal);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => EwalletConfirmSheet(
        phoneNumber: widget.phoneNumber,
        nominal: formattedValue,
        merchantName: widget.merchantName,
        merchantIconPath: widget.merchantIconPath,
        recipientMaskedName: widget.recipientMaskedName,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool hasNominal = _rawNominal.isNotEmpty;

    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      body: Column(
        children: [
          // 1. Header Ungu Figma
          Container(
            width: double.infinity,
            height: 110,
            color: const Color(0xFFC736FE),
            padding: const EdgeInsets.only(top: 45, left: 16, right: 18),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: const Icon(
                        Icons.arrow_back,
                        size: 26,
                        color: Color(0xFF52086B),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Text(
                      'E-Wallet',
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF52086B),
                      ),
                    ),
                  ],
                ),
                Image.asset(
                  'assets/images/ewallet_header_wallet.png',
                  width: 30,
                  height: 30,
                  fit: BoxFit.contain,
                ),
              ],
            ),
          ),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 2. Nama Merchant & Penerima
                  Text(
                    'Nama Merchant',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF1E1E1E),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(minHeight: 60),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFFE2E2E2),
                        width: 1.5,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x14000000),
                          blurRadius: 6,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Image.asset(
                          widget.merchantIconPath,
                          width: 32,
                          height: 32,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.merchantName,
                                style: GoogleFonts.poppins(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF1E1E1E),
                                ),
                              ),
                              if (widget.recipientMaskedName.isNotEmpty)
                                Text(
                                  '${widget.recipientMaskedName} • ${widget.phoneNumber}',
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: const Color(0xFF555555),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 22),

                  // 3. Masukan Nominal (Keyboard Standar HP Tema Light)
                  Text(
                    'Masukan Nominal',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF1E1E1E),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    height: 56,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD9D9D9),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFFB5B5B5),
                        width: 1.0,
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Text(
                          'Rp',
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF1E1E1E),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _nominalController,
                            keyboardType: TextInputType.number,
                            keyboardAppearance: Brightness.light,
                            textInputAction: TextInputAction.done,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(10),
                            ],
                            onChanged: _onNominalChanged,
                            onSubmitted: (_) => _openConfirmPopup(),
                            style: GoogleFonts.poppins(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF1E1E1E),
                              letterSpacing: 0.5,
                            ),
                            decoration: InputDecoration(
                              hintText: '0 (Min. 10.000)',
                              hintStyle: GoogleFonts.poppins(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF777777),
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

                  const SizedBox(height: 22),

                  // 4. Rekening Sumber (Hanya Xema, Sesuai Saldo Awal Akun, Tanpa Opsi Ubah)
                  Text(
                    'Rekening Sumber',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF1E1E1E),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(minHeight: 80),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFFE2E2E2),
                        width: 1.2,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x18000000),
                          blurRadius: 8,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: const Color(0xFFC736FE),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.account_balance_wallet_rounded,
                            color: Colors.white,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              ValueListenableBuilder<String>(
                                valueListenable: WalletService.userNameNotifier,
                                builder: (context, userName, _) {
                                  return Text(
                                    'Xema Wallet ($userName)',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.poppins(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF1E1E1E),
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: 2),
                              ValueListenableBuilder<double>(
                                valueListenable: WalletService.saldoNotifier,
                                builder: (context, _, __) {
                                  return FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      'Rp ${WalletService.formattedSaldo}',
                                      maxLines: 1,
                                      style: GoogleFonts.poppins(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: const Color(0xFF52086B),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),
                  ValueListenableBuilder<int>(
                    valueListenable: WalletService.usedFreeAdminCountNotifier,
                    builder: (context, _, __) {
                      final rem = WalletService.remainingFreeAdminQuota;
                      final feeText = rem > 0
                          ? 'Gratis biaya admin (sisa kuota $rem/10x transaksi)'
                          : 'Kuota gratis 10x habis • Biaya admin Rp 500';
                      return Text(
                        feeText,
                        style: GoogleFonts.poppins(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: rem > 0
                              ? const Color(0xFF1DB954)
                              : const Color(0xFF555555),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),

          // 5. Tombol Lanjutkan -> Munculkan Popup Konfirmasi Transaksi
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: hasNominal ? _openConfirmPopup : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: hasNominal
                        ? const Color(0xFFCA31FF)
                        : const Color(0xFFD4D4D4),
                    disabledBackgroundColor: const Color(0xFFD4D4D4),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    'Lanjutkan',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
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
