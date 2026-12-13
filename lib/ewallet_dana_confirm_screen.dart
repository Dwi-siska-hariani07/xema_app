import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'core/wallet_service.dart';
import 'core/xema_pin_view.dart';
import 'ewallet_dana_success_screen.dart';

class EwalletDanaConfirmScreen extends StatelessWidget {
  final String phoneNumber;
  final String nominal;
  final String merchantName;
  final String merchantIconPath;
  final int adminFee;

  const EwalletDanaConfirmScreen({
    super.key,
    required this.phoneNumber,
    required this.nominal,
    this.merchantName = 'DANA',
    this.merchantIconPath = 'assets/images/ewallet_dana_icon.png',
    this.adminFee = 500,
  });

  String _maskWords(String raw) {
    final parts = raw.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty);
    return parts.map((word) {
      final upper = word.toUpperCase();
      if (upper.length <= 2) return '$upper*';
      final keep = upper.length >= 4 ? 3 : 2;
      return '${upper.substring(0, keep)}${'*' * (upper.length - keep)}';
    }).join(' ');
  }

  String _resolveRecipientName(String displayPhone) {
    final normalized = displayPhone.replaceAll(RegExp(r'[^0-9]'), '');
    final myPhone = WalletService.userPhone.replaceAll(RegExp(r'[^0-9]'), '');
    if (normalized.isNotEmpty && normalized == myPhone) {
      return _maskWords(WalletService.userName);
    }
    const knownRecipients = <String, String>{
      '085189898989': 'SIS** DW*',
      '081234567890': 'RIN* PUT**',
      '085711223344': 'BUD* SAN****',
    };
    if (knownRecipients.containsKey(normalized)) {
      return knownRecipients[normalized]!;
    }
    final tail = normalized.length >= 4
        ? normalized.substring(normalized.length - 4)
        : normalized;
    return 'PENGGUNA ${merchantName.toUpperCase()} (*$tail)';
  }

  String _generateReferenceNumber() {
    final ms = DateTime.now().millisecondsSinceEpoch.toString();
    final suffix = ms.length > 8 ? ms.substring(ms.length - 8) : ms;
    return 'XMEW$suffix';
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final displayPhone =
        phoneNumber.isNotEmpty ? phoneNumber : '085189898989';
    final displayNominal =
        nominal.isNotEmpty ? nominal : '200.000';
    final baseAmount =
        int.tryParse(displayNominal.replaceAll(RegExp(r'[^0-9]'), '')) ?? 200000;
    final totalAmount = baseAmount + adminFee;
    final recipientName = _resolveRecipientName(displayPhone);
    final adminFeeLabel =
        adminFee == 0 ? 'Gratis' : 'Rp ${WalletService.formatRupiah(adminFee)}';

    return Scaffold(
      backgroundColor: Colors.white,
      body: SizedBox(
        width: size.width,
        height: size.height,
        child: FittedBox(
          fit: BoxFit.fill,
          alignment: Alignment.center,
          child: SizedBox(
            // Kanvas presisi 1:1 Figma (393 x 852)
            width: 393,
            height: 852,
            child: Stack(
              children: [
                // =============================================================
                // 1. LATAR BELAKANG HALAMAN DANA (Header + Merchant + Nominal)
                // =============================================================
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header Ungu
                    Container(
                      width: 393,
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

                    const SizedBox(height: 20),

                    // Kotak 1: Nama Merchant (DANA)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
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
                            width: 345,
                            height: 60,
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
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Row(
                              children: [
                                Image.asset(
                                  merchantIconPath,
                                  width: 32,
                                  height: 32,
                                  fit: BoxFit.contain,
                                ),
                                const SizedBox(width: 14),
                                Text(
                                  merchantName,
                                  style: GoogleFonts.poppins(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF1E1E1E),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 22),

                    // Kotak 2: Masukan Nominal (Rp 200.000)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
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
                            width: 345,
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
                                Text(
                                  displayNominal,
                                  style: GoogleFonts.poppins(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF1E1E1E),
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                // =============================================================
                // 2. BOTTOM SHEET KONFIRMASI TRANSAKSI (Figma Frame DANA4)
                // Berada di bagian bawah dengan handle bar abu-abu dan detail transaksi
                // =============================================================
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  height: 440,
                  child: Container(
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x26000000),
                          blurRadius: 16,
                          offset: Offset(0, -4),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Drag handle bar
                        Center(
                          child: Container(
                            width: 50,
                            height: 5,
                            decoration: BoxDecoration(
                              color: const Color(0xFFD6D6D6),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Judul: Konfirmasi Transaksi
                        Text(
                          'Konfirmasi Transaksi',
                          style: GoogleFonts.poppins(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1E1E1E),
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Info Merchant & Nomor Tujuan
                        Row(
                          children: [
                            Image.asset(
                              merchantIconPath,
                              width: 38,
                              height: 38,
                              fit: BoxFit.contain,
                            ),
                            const SizedBox(width: 14),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  merchantName,
                                  style: GoogleFonts.poppins(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF1E1E1E),
                                  ),
                                ),
                                Text(
                                  displayPhone,
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: const Color(0xFF555555),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),

                        const SizedBox(height: 14),
                        // Garis putus-putus
                        _buildDashedLine(),
                        const SizedBox(height: 12),

                        // Rincian Pembayaran
                        _buildRow('Nama Pelanggan', recipientName),
                        const SizedBox(height: 10),
                        _buildDashedLine(),
                        const SizedBox(height: 10),
                        _buildRow('Nominal Top UP', 'Rp $displayNominal'),
                        const SizedBox(height: 8),
                        _buildRow('Biaya Admin', adminFeeLabel),
                        const SizedBox(height: 8),
                        _buildRow(
                          'Total',
                          'Rp ${WalletService.formatRupiah(totalAmount)}',
                          isBold: true,
                        ),

                        const Spacer(),

                        // Tombol Ungu "Konfirmasi"
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            onPressed: () {
                              if (WalletService.saldo < totalAmount) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Saldo Xema Wallet tidak mencukupi.'),
                                    backgroundColor: Color(0xFFC62828),
                                  ),
                                );
                                return;
                              }
                              final refNo = _generateReferenceNumber();
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (pinCtx) => XemaPinView(
                                    onBack: () => Navigator.pop(pinCtx),
                                    onPinSuccess: (_) {
                                      WalletService.recordLocalAndSyncTransaction(
                                        type: 'ewallet',
                                        title: 'Top Up E-Wallet $merchantName',
                                        targetNumber: displayPhone,
                                        provider: merchantName,
                                        paymentMethod: 'Saldo Xema Wallet',
                                        totalAmount: totalAmount,
                                        adminFee: adminFee,
                                      );
                                      Navigator.pushReplacement(
                                        pinCtx,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              EwalletDanaSuccessScreen(
                                            phoneNumber: displayPhone,
                                            nominal: displayNominal,
                                            merchantName: merchantName,
                                            merchantIconPath: merchantIconPath,
                                            adminFee: adminFee,
                                            recipientName: recipientName,
                                            referenceNumber: refNo,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFCA31FF), // Ungu tombol Figma
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Text(
                              'Konfirmasi',
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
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

  Widget _buildRow(String title, String value, {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 13,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
            color: const Color(0xFF333333),
          ),
        ),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 13,
            fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
            color: const Color(0xFF1E1E1E),
          ),
        ),
      ],
    );
  }

  Widget _buildDashedLine() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final boxWidth = constraints.constrainWidth();
        const dashWidth = 5.0;
        const dashSpace = 3.0;
        final dashCount = (boxWidth / (dashWidth + dashSpace)).floor();
        return Flex(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          direction: Axis.horizontal,
          children: List.generate(dashCount, (_) {
            return const SizedBox(
              width: dashWidth,
              height: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(color: Color(0xFFD6D6D6)),
              ),
            );
          }),
        );
      },
    );
  }
}

