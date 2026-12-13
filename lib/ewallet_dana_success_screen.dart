import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'beranda_screen.dart';
import 'core/wallet_service.dart';

class EwalletDanaSuccessScreen extends StatelessWidget {
  final String phoneNumber;
  final String nominal;
  final String merchantName;
  final String merchantIconPath;
  final int adminFee;
  final String recipientName;
  final String referenceNumber;

  const EwalletDanaSuccessScreen({
    super.key,
    required this.phoneNumber,
    required this.nominal,
    this.merchantName = 'DANA',
    this.merchantIconPath = 'assets/images/ewallet_dana_icon.png',
    this.adminFee = 500,
    this.recipientName = '',
    this.referenceNumber = '',
  });

  String _formattedDateTime() {
    final now = DateTime.now();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    return '${now.day} ${months[now.month - 1]} ${now.year}, $hh:$mm WIB';
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final displayPhone = phoneNumber.isNotEmpty ? phoneNumber : '085189898989';
    final displayNominal = nominal.isNotEmpty ? nominal : '200.000';
    final baseAmount =
        int.tryParse(displayNominal.replaceAll(RegExp(r'[^0-9]'), '')) ?? 200000;
    final totalAmount = baseAmount + adminFee;
    final adminFeeLabel =
        adminFee == 0 ? 'Gratis' : 'Rp ${WalletService.formatRupiah(adminFee)}';
    final totalLabel = 'Rp ${WalletService.formatRupiah(totalAmount)}';
    final refNo = referenceNumber.isNotEmpty ? referenceNumber : 'XMEW20260001';
    final displayRecipient =
        recipientName.isNotEmpty ? recipientName : 'PENGGUNA $merchantName';
    final timeStr = _formattedDateTime();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SizedBox(
        width: size.width,
        height: size.height,
        child: FittedBox(
          fit: BoxFit.fill,
          alignment: Alignment.center,
          child: SizedBox(
            width: 393,
            height: 852,
            child: Stack(
              children: [
                // 1. Dome Ungu Atas (Ilustrasi Party Popper)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 240,
                  child: Image.asset(
                    'assets/images/ewallet_d5_top_dome.png',
                    fit: BoxFit.fill,
                  ),
                ),

                // Tombol Share / Salin Struk di Pojok Kanan Atas
                Positioned(
                  top: 38,
                  right: 20,
                  child: GestureDetector(
                    onTap: () {
                      final receiptText =
                          'Bukti Transaksi Xema - SUKSES!\n'
                          'Ref: $refNo\n'
                          'Merchant: $merchantName\n'
                          'Tujuan: $displayPhone ($displayRecipient)\n'
                          'Nominal: Rp $displayNominal\n'
                          'Biaya Admin: $adminFeeLabel\n'
                          'Total: $totalLabel\n'
                          'Waktu: $timeStr';
                      Clipboard.setData(ClipboardData(text: receiptText));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Bukti transaksi $merchantName disalin ke clipboard.',
                            style: GoogleFonts.poppins(fontSize: 12.5),
                          ),
                          backgroundColor: const Color(0xFF28A745),
                        ),
                      );
                    },
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Image.asset(
                        'assets/images/ewallet_share_icon.png',
                        width: 22,
                        height: 22,
                        color: Colors.white,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.share_outlined,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ),
                  ),
                ),

                // 2. Kartu Struk Transaksi Dinamis Bergaya Figma
                Positioned(
                  top: 175,
                  left: 16,
                  right: 16,
                  height: 590,
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8EEFF),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: const Color(0xFFE0B8F7),
                        width: 1.5,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x1F52086B),
                          blurRadius: 14,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          'Bukti Transaksi',
                          style: GoogleFonts.robotoSlab(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF52086B),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'SUKSES!',
                          style: GoogleFonts.poppins(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                            color: const Color(0xFF1DB954),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildDashedDivider(),
                        const SizedBox(height: 16),

                        // Info Merchant & Tujuan
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFEBD2FA)),
                          ),
                          child: Row(
                            children: [
                              Image.asset(
                                merchantIconPath,
                                width: 38,
                                height: 38,
                                fit: BoxFit.contain,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Top Up $merchantName',
                                      style: GoogleFonts.poppins(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                        color: const Color(0xFF1E1E1E),
                                      ),
                                    ),
                                    Text(
                                      displayPhone,
                                      style: GoogleFonts.poppins(
                                        fontSize: 12.5,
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

                        const SizedBox(height: 18),
                        _buildReceiptRow('Nomor Referensi', refNo),
                        const SizedBox(height: 10),
                        _buildReceiptRow('Nama Penerima', displayRecipient),
                        const SizedBox(height: 10),
                        _buildReceiptRow('Sumber Dana', 'Saldo Xema Wallet'),
                        const SizedBox(height: 10),
                        _buildReceiptRow('Tanggal & Waktu', timeStr),
                        const SizedBox(height: 14),
                        _buildDashedDivider(),
                        const SizedBox(height: 14),
                        _buildReceiptRow('Nominal Top Up', 'Rp $displayNominal'),
                        const SizedBox(height: 10),
                        _buildReceiptRow('Biaya Admin', adminFeeLabel),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEED3FF),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'TOTAL',
                                style: GoogleFonts.poppins(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF52086B),
                                ),
                              ),
                              Text(
                                totalLabel,
                                style: GoogleFonts.poppins(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                  color: const Color(0xFF52086B),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // 3. Tombol "OK" Kembali ke Beranda
                Positioned(
                  bottom: 14,
                  left: 14,
                  right: 14,
                  height: 48,
                  child: GestureDetector(
                    onTap: () {
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const BerandaScreen(),
                        ),
                        (route) => false,
                      );
                    },
                    child: Image.asset(
                      'assets/images/ewallet_d5_ok_btn.png',
                      fit: BoxFit.fill,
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

  Widget _buildReceiptRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF555555),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: GoogleFonts.poppins(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1E1E1E),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDashedDivider() {
    return LayoutBuilder(
      builder: (context, constraints) {
        const dashWidth = 6.0;
        const dashSpace = 4.0;
        final dashCount =
            (constraints.maxWidth / (dashWidth + dashSpace)).floor();
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(dashCount, (_) {
            return const SizedBox(
              width: dashWidth,
              height: 1.2,
              child: DecoratedBox(
                decoration: BoxDecoration(color: Color(0xFFD2A6EC)),
              ),
            );
          }),
        );
      },
    );
  }
}
