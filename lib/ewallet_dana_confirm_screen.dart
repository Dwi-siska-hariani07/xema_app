import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'core/wallet_service.dart';
import 'core/xema_pin_view.dart';
import 'ewallet_dana_success_screen.dart';

/// Konten popup Konfirmasi Transaksi E-Wallet agar muncul mulus di atas layar (bukan pindah halaman).
class EwalletConfirmSheet extends StatelessWidget {
  final String phoneNumber;
  final String nominal;
  final String merchantName;
  final String merchantIconPath;
  final String recipientMaskedName;

  const EwalletConfirmSheet({
    super.key,
    required this.phoneNumber,
    required this.nominal,
    this.merchantName = 'DANA',
    this.merchantIconPath = 'assets/images/ewallet_dana_icon.png',
    this.recipientMaskedName = '',
  });

  String _generateReferenceNumber() {
    final ms = DateTime.now().millisecondsSinceEpoch.toString();
    final suffix = ms.length > 8 ? ms.substring(ms.length - 8) : ms;
    return 'XMEW$suffix';
  }

  @override
  Widget build(BuildContext context) {
    final displayPhone =
        phoneNumber.isNotEmpty ? phoneNumber : '085189898989';
    final displayNominal = nominal.isNotEmpty ? nominal : '200.000';
    final baseAmount =
        int.tryParse(displayNominal.replaceAll(RegExp(r'[^0-9]'), '')) ?? 200000;

    final int adminFee = WalletService.calculateEwalletAdminFee();
    final int remainingQuota = WalletService.remainingFreeAdminQuota;
    final int totalAmount = baseAmount + adminFee;
    final String recipientName = recipientMaskedName.isNotEmpty
        ? recipientMaskedName
        : WalletService.maskNameWithX(
            WalletService.lookupLocalRecipientName(
                  displayPhone,
                  merchant: merchantName,
                ) ??
                'Akun $merchantName',
          );
    final String adminFeeLabel = adminFee == 0
        ? 'Gratis (Sisa $remainingQuota/10x)'
        : 'Rp ${WalletService.formatRupiah(adminFee)}';

    return Container(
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
      padding: EdgeInsets.fromLTRB(
        24,
        12,
        24,
        24 + MediaQuery.of(context).padding.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
          Text(
            'Konfirmasi Transaksi',
            style: GoogleFonts.poppins(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1E1E1E),
            ),
          ),
          const SizedBox(height: 14),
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
          _buildDashedLine(),
          const SizedBox(height: 12),
          _buildRow('Nama Pelanggan', recipientName),
          const SizedBox(height: 8),
          _buildRow('Sumber Dana', 'Saldo Xema Wallet'),
          const SizedBox(height: 10),
          _buildDashedLine(),
          const SizedBox(height: 10),
          _buildRow('Nominal Top UP', 'Rp $displayNominal'),
          const SizedBox(height: 8),
          _buildRow(
            'Biaya Admin',
            adminFeeLabel,
            valueColor: adminFee == 0 ? const Color(0xFF1DB954) : null,
          ),
          const SizedBox(height: 8),
          _buildRow(
            'Total',
            'Rp ${WalletService.formatRupiah(totalAmount)}',
            isBold: true,
          ),
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: () {
                if (WalletService.saldo < totalAmount) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Saldo Xema Wallet tidak mencukupi.'),
                      backgroundColor: Color(0xFFC62828),
                    ),
                  );
                  return;
                }
                final refNo = _generateReferenceNumber();
                final navigator = Navigator.of(context);
                navigator.pop();
                navigator.push(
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
                            builder: (_) => EwalletDanaSuccessScreen(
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
                backgroundColor: const Color(0xFFCA31FF),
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
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRow(
    String title,
    String value, {
    bool isBold = false,
    Color? valueColor,
  }) {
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
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
              color: valueColor ?? const Color(0xFF1E1E1E),
            ),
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
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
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

/// Layar cadangan jika dibuka langsung sebagai route penuh.
class EwalletDanaConfirmScreen extends StatelessWidget {
  final String phoneNumber;
  final String nominal;
  final String merchantName;
  final String merchantIconPath;
  final String recipientMaskedName;

  const EwalletDanaConfirmScreen({
    super.key,
    required this.phoneNumber,
    required this.nominal,
    this.merchantName = 'DANA',
    this.merchantIconPath = 'assets/images/ewallet_dana_icon.png',
    this.recipientMaskedName = '',
  });

  @override
  Widget build(BuildContext context) {
    final displayNominal = nominal.isNotEmpty ? nominal : '200.000';
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            height: 110,
            color: const Color(0xFFC736FE),
            padding: const EdgeInsets.only(top: 45, left: 16, right: 18),
            child: Row(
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
          ),
          Expanded(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: EwalletConfirmSheet(
                phoneNumber: phoneNumber,
                nominal: displayNominal,
                merchantName: merchantName,
                merchantIconPath: merchantIconPath,
                recipientMaskedName: recipientMaskedName,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
